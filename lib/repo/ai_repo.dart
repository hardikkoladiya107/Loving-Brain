import 'dart:convert';
import 'dart:io' as io;
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:loving_brain/core/ai_data_tools.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:mime/mime.dart';
import 'package:path_provider/path_provider.dart';

import '../model/transcribe_model.dart';

class AiRepo {
  AiRepo._();

  static final AiRepo _instance = AiRepo._();

  factory AiRepo() {
    return _instance;
  }

  static AiRepo get instance => _instance;

  static const Duration _callableTimeout = Duration(seconds: 45);

  String _mapFunctionsError(
    FirebaseFunctionsException e, {
    required String fallback,
    bool isVoice = false,
  }) {
    switch (e.code) {
      case 'not-found':
      case 'unavailable':
      case 'deadline-exceeded':
        return isVoice
            ? AppLocale.trStatic(
                LocaleKeys.voiceFeatureUnavailableError,
                'Voice service is temporarily unavailable. Check your connection or type your message.',
              )
            : fallback;
      case 'unauthenticated':
        return AppLocale.trStatic(
          LocaleKeys.signInRequiredTitle,
          'Sign-in required',
        );
      default:
        final String msg = (e.message ?? '').trim();
        if (msg.isNotEmpty && msg.toUpperCase() != 'NOT_FOUND') {
          return msg;
        }
        return fallback;
    }
  }

  // OpenAI Chat API is stateless. We don't "create" a conversation on their side.
  // We just return a success with a mock ID or null to proceed.
  Future<ApiResultStatus> createConversation({String? conversationName}) async {
    return ApiResultStatus.data(
      data: <String, dynamic>{
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );
  }

  Future<ApiResultStatus> getAllConversation({
    required String conversationId,
  }) async {
    return ApiResultStatus.data(data: <String, dynamic>{'items': <dynamic>[]});
  }

  Future<ApiResultStatus> transcribeAudio({required File file}) async {
    try {
      if (!await file.exists()) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.audioFileNotFound,
              'Audio file not found',
            ),
          ),
        );
      }
      final List<int> bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.audioFileEmpty,
              'Audio file is empty',
            ),
          ),
        );
      }
      if (bytes.length > 7 * 1024 * 1024) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.voiceAudioTooLargeError,
              'That voice recording is too long. Please keep voice questions under 2 minutes.',
            ),
          ),
        );
      }
      final String extension = file.path.split('.').last.toLowerCase();
      final String mimeType = extension == 'wav'
          ? 'audio/wav'
          : extension == 'mp3'
          ? 'audio/mpeg'
          : extension == 'webm'
          ? 'audio/webm'
          : 'audio/m4a';
      final String fileName = file.path.split('/').last;
      String activeLanguage = '';
      try {
        activeLanguage = AppLocale.normalizeLanguageCode(
          preferences.getString(AppLocale.selectedLanguagePrefKey),
        );
      } catch (_) {}

      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'transcribeAudio',
        options: HttpsCallableOptions(timeout: _callableTimeout),
      );
      final HttpsCallableResult<dynamic> response = await callable
          .call(<String, dynamic>{
            'audioBase64': base64Encode(bytes),
            'mimeType': mimeType,
            'fileName': fileName,
            if (activeLanguage.isNotEmpty && activeLanguage != 'en')
              'language': activeLanguage,
          });
      final dynamic data = response.data;
      if (data is Map) {
        final String text = data['text']?.toString() ?? '';
        return ApiResultStatus.data(data: <String, dynamic>{'text': text});
      }
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.emptyTranscriptionResponse,
            'Empty transcription response',
          ),
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      return ApiResultStatus.error(
        error: Exception(
          _mapFunctionsError(
            e,
            fallback: AppLocale.trStatic(
              LocaleKeys.transcriptionFailed,
              'Transcription failed',
            ),
            isVoice: true,
          ),
        ),
      );
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Synthesizes warm natural voice output (MP3) for Brainy AI text responses
  /// and caches it locally by content hash so repeated replays are instant.
  Future<ApiResultStatus<File>> synthesizeSpeech({
    required String text,
    String voice = 'nova',
  }) async {
    final String normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) {
      return ApiResultStatus<File>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.noResponseTextToReadAloud,
            'No response text available to read aloud.',
          ),
        ),
      );
    }
    final String bounded = normalized.length > 1800
        ? normalized.substring(0, 1800)
        : normalized;

    try {
      final Directory tempDir = await getTemporaryDirectory();
      final int contentHash = Object.hash(bounded, voice);
      final File cachedFile = File(
        '${tempDir.path}/brainy_tts_${contentHash.abs()}.mp3',
      );
      if (await cachedFile.exists() && await cachedFile.length() > 0) {
        return ApiResultStatus<File>.data(data: cachedFile);
      }

      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'brainySpeak',
        options: HttpsCallableOptions(timeout: _callableTimeout),
      );
      final HttpsCallableResult<dynamic> response = await callable.call(
        <String, dynamic>{'text': bounded, 'voice': voice},
      );
      final dynamic data = response.data;
      if (data is Map) {
        final String base64Audio = data['audioBase64']?.toString().trim() ?? '';
        if (base64Audio.isEmpty) {
          return ApiResultStatus<File>.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.voiceAudioEmpty,
                'Voice audio was empty.',
              ),
            ),
          );
        }
        final List<int> bytes = base64Decode(base64Audio);
        if (bytes.isEmpty) {
          return ApiResultStatus<File>.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.voiceAudioDecodeFailed,
                'Voice audio could not be decoded.',
              ),
            ),
          );
        }
        await cachedFile.writeAsBytes(bytes, flush: true);
        return ApiResultStatus<File>.data(data: cachedFile);
      }
      return ApiResultStatus<File>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.voiceOutputUnavailable,
            'Voice output is unavailable right now.',
          ),
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      return ApiResultStatus<File>.error(
        error: Exception(
          _mapFunctionsError(
            e,
            fallback: AppLocale.trStatic(
              LocaleKeys.voiceOutputFailed,
              'Voice output failed.',
            ),
            isVoice: true,
          ),
        ),
      );
    } catch (e) {
      return ApiResultStatus<File>.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus> createResponse({
    required String conversationId,
    required String messageText,
    File? imageFile,
    List<File>? imageFiles,
    File? audioFile,
    bool forceTranscribeAudio = false,
    List<Map<String, dynamic>>? history,
    String? systemPrompt,
  }) async {
    try {
      String finalText = messageText;

      final String cleanDraft = finalText.trim();
      final String localizedVoicePlaceholder = AppLocale.trStatic(
        LocaleKeys.chipVoiceNote,
        'Voice note',
      ).trim().toLowerCase();
      final bool isPlaceholderText =
          cleanDraft.isEmpty ||
          cleanDraft.toLowerCase() == 'voice note' ||
          cleanDraft.toLowerCase() == localizedVoicePlaceholder;
      final bool needsTranscription =
          audioFile != null && (forceTranscribeAudio || isPlaceholderText);
      String? resolvedTranscript;
      if (needsTranscription) {
        String? transcriptionErrMsg;
        final ApiResultStatus audioFileResponse = await transcribeAudio(
          file: audioFile,
        );
        audioFileResponse.whenOrNull(
          data: (dynamic data) {
            final TranscribeModel transcribeModel = TranscribeModel.fromJson(
              data as Map<String, dynamic>,
            );
            final String? transcribedText = transcribeModel.text;
            if (transcribedText != null && transcribedText.trim().isNotEmpty) {
              resolvedTranscript = transcribedText.trim();
              if (isPlaceholderText) {
                finalText = resolvedTranscript!;
              } else {
                finalText += '\n[Audio Transcription]: $resolvedTranscript';
              }
            }
          },
          error: (Exception err) {
            transcriptionErrMsg = err
                .toString()
                .replaceAll('Exception: ', '')
                .trim();
          },
        );
        if (resolvedTranscript == null && isPlaceholderText) {
          return ApiResultStatus.error(
            error: Exception(
              transcriptionErrMsg != null && transcriptionErrMsg!.isNotEmpty
                  ? transcriptionErrMsg!
                  : AppLocale.trStatic(
                      LocaleKeys.brainyVoiceTranscribeFailedRetry,
                      'Could not transcribe your voice note right now. Please tap Try again or type your question.',
                    ),
            ),
          );
        }
      }

      final List<File> effectiveImages = <File>[];
      if (imageFiles != null && imageFiles.isNotEmpty) {
        effectiveImages.addAll(imageFiles);
      } else if (imageFile != null) {
        effectiveImages.add(imageFile);
      }

      final String? ownerUid = Firebase.apps.isNotEmpty
          ? (FirebaseAuth.instance.currentUser?.uid ??
                preferences.getUserModel()?.uid)
          : preferences.getUserModel()?.uid;
      final List<String> imageUrls = <String>[];
      for (final File img in effectiveImages) {
        if (!await img.exists()) continue;
        try {
          final ApiResultStatus uploaded = await uploadFileToFirebaseStorage(
            file: img,
            referenceId: (ownerUid != null && ownerUid.trim().isNotEmpty)
                ? ownerUid.trim()
                : conversationId,
          );
          if (uploaded is Data) {
            final dynamic data = uploaded.data;
            if (data is String && data.isNotEmpty) {
              imageUrls.add(data);
            }
          }
        } catch (_) {}
      }

      if (effectiveImages.isNotEmpty && imageUrls.isEmpty) {
        return ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.photoUploadFailedError,
              'Could not upload your photo right now. Check your connection and try again.',
            ),
          ),
        );
      }

      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'brainyChat',
        options: HttpsCallableOptions(timeout: _callableTimeout),
      );
      final List<Map<String, dynamic>> toolTail = <Map<String, dynamic>>[];
      for (int round = 0; round < 3; round++) {
        final bool allowTools = round < 2;
        final HttpsCallableResult<dynamic> response = await callable
            .call(<String, dynamic>{
              'messageText': finalText,
              'systemPrompt': systemPrompt,
              'history': history ?? <Map<String, dynamic>>[],
              'imageUrls': imageUrls,
              'tools': allowTools
                  ? AiDataTools.openAiTools
                  : <Map<String, dynamic>>[],
              'toolTail': toolTail,
            })
            .timeout(_callableTimeout);

        final dynamic data = response.data;
        if (data is! Map) {
          return ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.failedToGetResponse,
                'Failed to get response',
              ),
            ),
          );
        }
        final List<dynamic> toolCalls = data['toolCalls'] is List
            ? data['toolCalls'] as List<dynamic>
            : <dynamic>[];
        if (toolCalls.isEmpty) {
          final String content = data['text']?.toString() ?? '';
          if (content.trim().isNotEmpty) {
            return ApiResultStatus.data(
              data: <String, dynamic>{
                if (resolvedTranscript != null)
                  'transcribedText': resolvedTranscript,
                'output': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'type': 'message',
                    'role': 'assistant',
                    'content': <Map<String, dynamic>>[
                      <String, dynamic>{'type': 'text', 'text': content},
                    ],
                  },
                ],
              },
            );
          }
          return ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.failedToGetResponse,
                'Failed to get response',
              ),
            ),
          );
        }

        final dynamic assistantMessage = data['assistantMessage'];
        final int tailBefore = toolTail.length;
        if (assistantMessage is Map) {
          toolTail.add(Map<String, dynamic>.from(assistantMessage));
        }
        int answeredCalls = 0;
        for (final dynamic call in toolCalls) {
          if (call is! Map) continue;
          final String callId = call['id']?.toString() ?? '';
          final dynamic function = call['function'];
          if (callId.isEmpty || function is! Map) continue;
          final String name = function['name']?.toString() ?? '';
          if (name.isEmpty) continue;
          Map<String, dynamic> arguments = <String, dynamic>{};
          final dynamic rawArguments = function['arguments'];
          if (rawArguments is String && rawArguments.trim().isNotEmpty) {
            try {
              final dynamic decoded = jsonDecode(rawArguments);
              if (decoded is Map) {
                arguments = Map<String, dynamic>.from(decoded);
              }
            } catch (_) {}
          } else if (rawArguments is Map) {
            arguments = Map<String, dynamic>.from(rawArguments);
          }
          String output;
          try {
            output = await AiDataTools.executeTool(name, arguments);
          } catch (_) {
            output = jsonEncode(<String, dynamic>{
              'error': AppLocale.trStatic(
                LocaleKeys.couldNotReadRecordNow,
                'Could not read that record just now.',
              ),
            });
          }
          toolTail.add(<String, dynamic>{
            'role': 'tool',
            'tool_call_id': callId,
            'content': output,
          });
          answeredCalls += 1;
        }
        if (answeredCalls == 0) {
          toolTail.removeRange(tailBefore, toolTail.length);
        }
      }
      return ApiResultStatus.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.failedToGetResponse,
            'Failed to get response',
          ),
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      return ApiResultStatus.error(
        error: Exception(
          _mapFunctionsError(
            e,
            fallback: AppLocale.trStatic(
              LocaleKeys.failedToGetResponse,
              'Failed to get response',
            ),
          ),
        ),
      );
    } on Exception catch (e) {
      return ApiResultStatus.error(error: e);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  String _resolveUploadOwnerId(String? referenceId) {
    if (Firebase.apps.isNotEmpty) {
      final String authUid =
          FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
      if (authUid.isNotEmpty) {
        return authUid;
      }
    }
    final String candidate = referenceId?.trim() ?? '';
    if (candidate.isEmpty || candidate.toUpperCase() == 'TEST') {
      return '';
    }
    return candidate;
  }

  Future<ApiResultStatus> uploadFileToFirebaseStorage({
    required File file,
    required String? referenceId,
  }) async {
    try {
      final String ownerId = _resolveUploadOwnerId(referenceId);
      if (ownerId.isEmpty) {
        return ApiResultStatus.error(
          error: Exception('Authentication required for photo upload.'),
        );
      }
      final String rawName = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'chat_image.jpg';
      final String fileName =
          '${DateTime.now().microsecondsSinceEpoch}_$rawName';
      final String mimeType = lookupMimeType(file.path) ?? 'image/jpeg';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('ai-chat-images')
          .child(ownerId)
          .child(fileName);
      final SettableMetadata metadata = SettableMetadata(contentType: mimeType);
      final UploadTask uploadTask = ref.putFile(io.File(file.path), metadata);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return ApiResultStatus.data(data: downloadUrl);
    } on FirebaseException catch (e) {
      return ApiResultStatus.error(error: e);
    } on Exception catch (e) {
      return ApiResultStatus.error(error: e);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  Future<ApiResultStatus> uploadAudioFileToFirebaseStorage({
    required File file,
    required String? referenceId,
  }) async {
    try {
      final String ownerId = _resolveUploadOwnerId(referenceId);
      if (ownerId.isEmpty) {
        return ApiResultStatus.error(
          error: Exception('Authentication required for audio upload.'),
        );
      }
      final String rawName = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'chat_audio.m4a';
      final String fileName =
          '${DateTime.now().microsecondsSinceEpoch}_$rawName';
      final String mimeType = lookupMimeType(file.path) ?? 'audio/mp4';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('ai-chat-audio')
          .child(ownerId)
          .child(fileName);
      final SettableMetadata metadata = SettableMetadata(contentType: mimeType);
      final UploadTask uploadTask = ref.putFile(io.File(file.path), metadata);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return ApiResultStatus.data(data: downloadUrl);
    } on FirebaseException catch (e) {
      return ApiResultStatus.error(error: e);
    } on Exception catch (e) {
      return ApiResultStatus.error(error: e);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }
}
