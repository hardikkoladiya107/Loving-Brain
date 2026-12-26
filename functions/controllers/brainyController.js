/**
 * Brainy AI callables — OpenAI stays server-side.
 * Requires OPENAI_API_KEY in the function environment.
 */
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const {
  isOlderThanRetentionDays,
  CONVERSATION_RETENTION_DAYS,
} = require("../services/brainyRetention");
const {
  buildServerBrainySystemPrompt,
  enforceAndConsumeBrainyQuota,
} = require("../services/brainySecurity");

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

const OPENAI_CHAT_URL = "https://api.openai.com/v1/chat/completions";
const OPENAI_TRANSCRIBE_URL = "https://api.openai.com/v1/audio/transcriptions";
const OPENAI_SPEECH_URL = "https://api.openai.com/v1/audio/speech";
const ALLOWED_TTS_VOICES = new Set(["nova", "alloy", "shimmer", "echo", "fable", "onyx"]);

/**
 * @return {string}
 */
function requireOpenAiKey() {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    logger.error("OPENAI_API_KEY configuration is missing at runtime.");
    throw new HttpsError("failed-precondition", "AI service is unconfigured.");
  }
  return apiKey;
}

/**
 * Ensures the callable request has an authenticated Firebase user.
 * @param {object} request Callable request payload.
 * @return {string} Authenticated user UID.
 */
function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  return request.auth.uid;
}

/**
 * brainyChat
 * Accepts systemPrompt, history, messageText, optional imageUrls.
 * Returns { text: string }.
 */
exports.brainyChat = onCall(
    {
      timeoutSeconds: 60,
      memory: "512MiB",
    },
    async (request) => {
      const uid = requireAuth(request);
      const apiKey = requireOpenAiKey();
      const data = request.data || {};
      const messageText =
      typeof data.messageText === "string" ? data.messageText.trim() : "";
      if (!messageText) {
        throw new HttpsError("invalid-argument", "messageText is required.");
      }

      const isToolContinuation =
        Array.isArray(data.toolTail) && data.toolTail.length > 0;
      await enforceAndConsumeBrainyQuota(db, uid, {
        kind: "chat",
        skipIncrement: isToolContinuation,
      });

      const systemPrompt = buildServerBrainySystemPrompt(data);

      const messages = [
        {role: "system", content: systemPrompt},
      ];

      const historyLimit = 20;
      if (Array.isArray(data.history)) {
        const slicedHistory = data.history.slice(-historyLimit);
        for (const item of slicedHistory) {
          if (!item || typeof item !== "object") continue;
          const role = item.role === "assistant" ? "assistant" : "user";
          const content =
          typeof item.content === "string" ? item.content.slice(0, 4000) : "";
          if (content.trim()) {
            messages.push({role, content});
          }
        }
      }

      const imageUrls = Array.isArray(data.imageUrls) ?
        data.imageUrls
            .filter(
                (u) =>
                  typeof u === "string" &&
                  (u.startsWith("https://firebasestorage.googleapis.com/") ||
                    u.startsWith("https://storage.googleapis.com/")),
            )
            .slice(0, 4) :
        [];

      if (imageUrls.length > 0) {
        const content = [{type: "text", text: messageText}];
        for (const url of imageUrls) {
          content.push({
            type: "image_url",
            image_url: {url},
          });
        }
        messages.push({role: "user", content});
      } else {
        messages.push({role: "user", content: messageText});
      }

      appendToolTail(messages, data.toolTail);

      const tools = sanitizeTools(data.tools);
      const body = {
        model: "gpt-4o",
        messages,
        temperature: 0.4,
      };
      if (tools && tools.length > 0) {
        body.tools = tools;
        body.tool_choice = "auto";
      }

      let response;
      const controller = new AbortController();
      const timeoutHandle = setTimeout(() => controller.abort(), 30000);
      try {
        response = await fetch(OPENAI_CHAT_URL, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${apiKey}`,
          },
          body: JSON.stringify(body),
          signal: controller.signal,
        });
      } catch (err) {
        logger.error("OpenAI chat network error", err);
        throw new HttpsError("internal", "Failed to reach AI service.");
      } finally {
        clearTimeout(timeoutHandle);
      }

      if (!response.ok) {
        const bodyText = await response.text().catch(() => "");
        logger.error("OpenAI chat error", {
          status: response.status,
          body: bodyText.slice(0, 500),
        });
        throw new HttpsError("internal", "AI service returned an error.");
      }

      const json = await response.json();
      const message = json?.choices?.[0]?.message || {};
      const toolCalls = Array.isArray(message.tool_calls) ?
        message.tool_calls :
        [];
      if (toolCalls.length > 0) {
        return {
          text: "",
          toolCalls: toolCalls.map((call) => ({
            id: call.id,
            type: "function",
            function: {
              name: call?.function?.name || "",
              arguments: call?.function?.arguments || "{}",
            },
          })),
          assistantMessage: {
            role: "assistant",
            content: typeof message.content === "string" ?
              message.content :
              null,
            tool_calls: toolCalls,
          },
        };
      }
      const text = message?.content?.toString()?.trim() || "";
      if (!text) {
        throw new HttpsError("internal", "Empty AI response.");
      }
      return {text};
    },
);

/**
 * Keeps only the function tools the app is allowed to offer.
 * @param {unknown} raw
 * @return {Array<Object>|null}
 */
function sanitizeTools(raw) {
  if (!Array.isArray(raw)) return null;
  const allowed = new Set([
    "get_child_profile",
    "get_today_summary",
    "get_recent_sleep_logs",
    "get_recent_tantrum_logs",
    "get_recent_mood_and_notes",
    "get_health_and_essentials",
  ]);
  const tools = [];
  for (const tool of raw) {
    const name = tool?.function?.name;
    if (tool?.type !== "function" || !allowed.has(name)) continue;
    tools.push(tool);
    if (tools.length >= 8) break;
  }
  return tools;
}

/**
 * Appends a validated assistant/tool tail so a follow-up call can continue.
 * @param {Array<Object>} messages
 * @param {unknown} raw
 */
function appendToolTail(messages, raw) {
  if (!Array.isArray(raw)) return;
  const allowedTools = new Set([
    "get_child_profile",
    "get_today_summary",
    "get_recent_sleep_logs",
    "get_recent_tantrum_logs",
    "get_recent_mood_and_notes",
    "get_health_and_essentials",
  ]);
  for (const item of raw) {
    if (!item || typeof item !== "object") continue;
    if (item.role === "assistant" && Array.isArray(item.tool_calls)) {
      const calls = item.tool_calls
          .filter(
              (call) =>
                call &&
                call.id &&
                call.function &&
                allowedTools.has(call.function.name),
          )
          .slice(0, 6)
          .map((call) => ({
            id: String(call.id),
            type: "function",
            function: {
              name: String(call.function.name),
              arguments: typeof call.function.arguments === "string" ?
                call.function.arguments.slice(0, 4000) :
                JSON.stringify(call.function.arguments || {}),
            },
          }));
      if (calls.length > 0) {
        messages.push({
          role: "assistant",
          content: typeof item.content === "string" ? item.content : null,
          tool_calls: calls,
        });
      }
    } else if (
      item.role === "tool" &&
      typeof item.tool_call_id === "string" &&
      typeof item.content === "string"
    ) {
      messages.push({
        role: "tool",
        tool_call_id: item.tool_call_id,
        content: item.content.slice(0, 12000),
      });
    }
  }
}

/**
 * transcribeAudio
 * Accepts base64 audio + mimeType + fileName.
 * Returns { text: string }.
 */
exports.transcribeAudio = onCall(
    {
      timeoutSeconds: 60,
      memory: "512MiB",
    },
    async (request) => {
      const uid = requireAuth(request);
      const apiKey = requireOpenAiKey();
      const data = request.data || {};
      const base64 =
      typeof data.audioBase64 === "string" ? data.audioBase64.trim() : "";
      if (!base64) {
        throw new HttpsError("invalid-argument", "audioBase64 is required.");
      }

      await enforceAndConsumeBrainyQuota(db, uid, {kind: "transcribe"});

      const mimeType =
      typeof data.mimeType === "string" && data.mimeType.trim() ?
        data.mimeType.trim() :
        "audio/m4a";
      const fileName =
      typeof data.fileName === "string" && data.fileName.trim() ?
        data.fileName.trim() :
        "audio.m4a";

      let buffer;
      try {
        buffer = Buffer.from(base64, "base64");
      } catch (err) {
        throw new HttpsError("invalid-argument", "Invalid audioBase64.");
      }
      if (!buffer.length) {
        throw new HttpsError("invalid-argument", "Empty audio payload.");
      }
      if (buffer.length > 8 * 1024 * 1024) {
        throw new HttpsError("invalid-argument", "Audio payload too large.");
      }

      const form = new FormData();
      form.append(
          "file",
          new Blob([buffer], {type: mimeType}),
          fileName,
      );
      form.append("model", "whisper-1");
      if (typeof data.language === "string" && /^[a-z]{2}$/i.test(data.language.trim())) {
        form.append("language", data.language.trim().toLowerCase());
      }
      form.append(
          "prompt",
          "LovingBrain parenting question about sleep, feeding, milestones, tantrums, or child health.",
      );

      let response;
      const controller = new AbortController();
      const timeoutHandle = setTimeout(() => controller.abort(), 30000);
      try {
        response = await fetch(OPENAI_TRANSCRIBE_URL, {
          method: "POST",
          headers: {
            Authorization: `Bearer ${apiKey}`,
          },
          body: form,
          signal: controller.signal,
        });
      } catch (err) {
        logger.error("OpenAI transcribe network error", err);
        throw new HttpsError("internal", "Failed to reach transcription.");
      } finally {
        clearTimeout(timeoutHandle);
      }

      if (!response.ok) {
        const bodyText = await response.text().catch(() => "");
        logger.error("OpenAI transcribe error", {
          status: response.status,
          body: bodyText.slice(0, 500),
        });
        throw new HttpsError("internal", "Transcription failed.");
      }

      const json = await response.json();
      const text = typeof json?.text === "string" ? json.text.trim() : "";
      return {text};
    },
);

/**
 * Normalizes and validates a TTS request payload for Brainy voice output.
 * @param {object} raw
 * @return {{text: string, voice: string}}
 */
function buildSpeechRequestPayload(raw = {}) {
  const cleanText = typeof raw.text === "string" ?
    raw.text.replace(/\s+/g, " ").trim() :
    "";
  if (!cleanText) {
    throw new HttpsError("invalid-argument", "Speech text is required.");
  }
  const requestedVoice = typeof raw.voice === "string" ?
    raw.voice.trim().toLowerCase() :
    "";
  const voice = ALLOWED_TTS_VOICES.has(requestedVoice) ? requestedVoice : "nova";
  return {
    text: cleanText.slice(0, 1800),
    voice,
  };
}

/**
 * brainySpeak
 * Converts Brainy AI guidance text into warm spoken audio (MP3 base64).
 * Accepts { text: string, voice?: string }.
 * Returns { audioBase64: string, mimeType: "audio/mpeg", voice: string }.
 */
exports.brainySpeak = onCall(
    {
      timeoutSeconds: 60,
      memory: "512MiB",
    },
    async (request) => {
      const uid = requireAuth(request);
      const apiKey = requireOpenAiKey();
      const {text, voice} = buildSpeechRequestPayload(request.data || {});
      await enforceAndConsumeBrainyQuota(db, uid, {kind: "speak"});

      let response;
      const controller = new AbortController();
      const timeoutHandle = setTimeout(() => controller.abort(), 30000);
      try {
        response = await fetch(OPENAI_SPEECH_URL, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${apiKey}`,
          },
          body: JSON.stringify({
            model: "tts-1",
            input: text,
            voice,
            response_format: "mp3",
            speed: 0.98,
          }),
          signal: controller.signal,
        });
      } catch (err) {
        logger.error("OpenAI speech network error", err);
        throw new HttpsError("internal", "Failed to reach voice output service.");
      } finally {
        clearTimeout(timeoutHandle);
      }

      if (!response.ok) {
        const bodyText = await response.text().catch(() => "");
        logger.error("OpenAI speech error", {
          status: response.status,
          body: bodyText.slice(0, 500),
        });
        throw new HttpsError("internal", "Voice synthesis failed.");
      }

      const arrayBuf = await response.arrayBuffer();
      const buffer = Buffer.from(arrayBuf);
      if (!buffer.length) {
        throw new HttpsError("internal", "Empty voice output returned.");
      }
      return {
        audioBase64: buffer.toString("base64"),
        mimeType: "audio/mpeg",
        voice,
      };
    },
);

exports.buildSpeechRequestPayload = buildSpeechRequestPayload;

/**
 * Deletes chats subcollection + Storage objects, then the conversation doc.
 * @param {string} uid
 * @param {FirebaseFirestore.DocumentReference} convRef
 */
async function deleteConversationTree(uid, convRef) {
  const chatsSnap = await convRef.collection("chats").get();
  const storage = admin.storage().bucket();
  const batchSize = 400;
  let batch = db.batch();
  let ops = 0;

  for (const chatDoc of chatsSnap.docs) {
    const data = chatDoc.data() || {};
    const urls = [];
    if (typeof data.image_network_path === "string" &&
        data.image_network_path) {
      urls.push(data.image_network_path);
    }
    if (Array.isArray(data.image_network_paths)) {
      for (const u of data.image_network_paths) {
        if (typeof u === "string" && u) urls.push(u);
      }
    }
    if (typeof data.audio_network_path === "string" &&
        data.audio_network_path) {
      urls.push(data.audio_network_path);
    }
    for (const url of urls) {
      try {
        const match = url.match(/\/o\/([^?]+)/);
        if (match && match[1]) {
          const path = decodeURIComponent(match[1]);
          await storage.file(path).delete({ignoreNotFound: true});
        }
      } catch (err) {
        logger.warn("Storage delete skipped", {url, err: String(err)});
      }
    }
    batch.delete(chatDoc.ref);
    ops += 1;
    if (ops >= batchSize) {
      await batch.commit();
      batch = db.batch();
      ops = 0;
    }
  }
  if (ops > 0) {
    await batch.commit();
  }
  await convRef.delete();
}

/**
 * Daily cleanup of Brainy conversations older than retention window.
 * Saved guidance is left in place.
 */
exports.purgeExpiredBrainyConversations = onSchedule(
    {
      schedule: "every 24 hours",
      timeoutSeconds: 540,
      memory: "512MiB",
    },
    async () => {
      const usersSnap = await db.collection("users").select().get();
      const now = new Date();
      let deleted = 0;

      for (const userDoc of usersSnap.docs) {
        const convSnap = await userDoc.ref.collection("conversations").get();
        for (const convDoc of convSnap.docs) {
          const data = convDoc.data() || {};
          let createdAt = null;
          if (data.created_at && typeof data.created_at.toDate === "function") {
            createdAt = data.created_at.toDate();
          } else {
            const ms = Number(convDoc.id);
            if (!Number.isNaN(ms) && ms > 1000000000000) {
              createdAt = new Date(ms);
            }
          }
          if (!createdAt) continue;
          if (!isOlderThanRetentionDays(
              createdAt,
              now,
              CONVERSATION_RETENTION_DAYS,
          )) {
            continue;
          }
          try {
            await deleteConversationTree(userDoc.id, convDoc.ref);
            deleted += 1;
          } catch (err) {
            logger.error("Failed to purge conversation", {
              uid: userDoc.id,
              conversationId: convDoc.id,
              err: String(err),
            });
          }
        }
      }
      logger.info("Brainy retention purge complete", {
        deleted,
        retentionDays: CONVERSATION_RETENTION_DAYS,
      });
    },
);

exports.deleteConversationTree = deleteConversationTree;
