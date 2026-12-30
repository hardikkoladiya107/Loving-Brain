const logger = require("firebase-functions/logger");

let _tasksClient = null;

/**
 * Lazily instantiates CloudTasksClient so non-scheduler callables avoid
 * loading google-gax/gRPC/protobuf descriptors during cold start.
 * @return {object}
 */
function getTasksClient() {
  if (!_tasksClient) {
    const {CloudTasksClient} = require("@google-cloud/tasks");
    _tasksClient = new CloudTasksClient();
  }
  return _tasksClient;
}

/** Region where Cloud Functions and the queue live (must match). */
const LOCATION = "us-central1";

/** Cloud Tasks queue used for scheduled notifications. */
const QUEUE_NAME = "notification-queue";

/**
 * Returns config for scheduling notification tasks.
 * Call from trigger context so GCLOUD_PROJECT is set.
 * @return {{projectId: string, location: string, queueName: string,
 *   functionUrl: string}}
 */
function getSchedulingConfig() {
  const projectId = process.env.GCLOUD_PROJECT;
  if (!projectId) {
    throw new Error("GCLOUD_PROJECT is not set");
  }
  return {
    projectId,
    location: LOCATION,
    queueName: QUEUE_NAME,
    functionUrl:
      `https://${LOCATION}-${projectId}.cloudfunctions.net/sendScheduledNotification`,
  };
}

/**
 * Sanitizes a string for use as Cloud Tasks task ID (letters, numbers, -, _).
 * @param {string} id - Raw id (e.g. childId or eventId).
 * @return {string} Sanitized id.
 */
function sanitizeTaskId(id) {
  return String(id).replace(/[^a-zA-Z0-9_-]/g, "_");
}

/**
 * Schedules a task in Google Cloud Tasks.
 * @param {string} project - The GCP project ID.
 * @param {string} location - The GCP location (e.g., 'us-central1').
 * @param {string} queue - The Cloud Tasks queue name.
 * @param {string} functionUrl - The URL of the worker function to call.
 * @param {object} payload - The JSON payload to send to the worker.
 * @param {number} scheduleTimeSeconds - The epoch timestamp (in seconds)
 * when the task should run.
 * @param {string} [taskId] - Optional task ID for deduplication. If provided
 * and a task with this ID already exists, create is skipped (avoids duplicate
 * notifications on document re-writes).
 */
async function scheduleTask(
    project, location, queue, functionUrl, payload, scheduleTimeSeconds,
    taskId = null) {
  const tasksClient = getTasksClient();
  const parent = tasksClient.queuePath(project, location, queue);

  const serviceAccountEmail =
    process.env.CLOUD_TASKS_SERVICE_ACCOUNT ||
    `${project}@appspot.gserviceaccount.com`;
  const taskHeaders = {
    "Content-Type": "application/json",
  };
  if (process.env.CLOUD_TASKS_SHARED_SECRET) {
    taskHeaders["X-CloudTasks-Secret"] = process.env.CLOUD_TASKS_SHARED_SECRET;
  }

  const task = {
    httpRequest: {
      httpMethod: "POST",
      url: functionUrl,
      headers: taskHeaders,
      body: Buffer.from(JSON.stringify(payload)).toString("base64"),
      oidcToken: {
        serviceAccountEmail,
        audience: functionUrl,
      },
    },
    scheduleTime: {
      seconds: scheduleTimeSeconds,
    },
  };

  if (taskId) {
    const safeId = sanitizeTaskId(taskId);
    if (safeId.length > 0) {
      task.name = `${parent}/tasks/${safeId}`;
    }
  }

  try {
    const [response] = await tasksClient.createTask({parent, task});
    logger.info(`Started task ${response.name}`);
    return response.name;
  } catch (error) {
    const msg = error.message || "";
    const isAlreadyExists = error.code === 6 ||
      /ALREADY_EXISTS|already exists/i.test(msg);
    if (isAlreadyExists && taskId) {
      logger.info("Task already scheduled, skipping duplicate", {taskId});
      return null;
    }
    logger.error("Error scheduling task:", error);
    throw error;
  }
}

/**
 * Deletes an already scheduled Cloud Task by its task id.
 * Ignores NOT_FOUND errors when the task has already executed or been removed.
 * @param {string} projectId - GCP Project ID.
 * @param {string} location - GCP Region.
 * @param {string} queueName - Cloud Tasks queue name.
 * @param {string} taskId - Deterministic task identifier.
 * @return {Promise<boolean>}
 */
async function deleteTask(projectId, location, queueName, taskId) {
  const safeId = sanitizeTaskId(taskId);
  if (!safeId) return false;
  const tasksClient = getTasksClient();
  const parent = tasksClient.queuePath(projectId, location, queueName);
  const name = `${parent}/tasks/${safeId}`;
  try {
    await tasksClient.deleteTask({name});
    logger.info(`Deleted scheduled task ${name}`);
    return true;
  } catch (error) {
    const msg = error.message || "";
    const isNotFound = error.code === 5 || /NOT_FOUND|not found/i.test(msg);
    if (isNotFound) {
      return false;
    }
    logger.warn("Error deleting task:", {name, error: String(error)});
    return false;
  }
}

module.exports = {scheduleTask, deleteTask, getSchedulingConfig};
