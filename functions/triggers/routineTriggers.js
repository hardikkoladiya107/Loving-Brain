/**
 * Firestore trigger: when a child document is written, schedule a Cloud Task
 * for each future routine time and delete stale tasks for removed/edited
 * routines.
 */
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");
const {
  scheduleTask,
  deleteTask,
  getSchedulingConfig,
} = require("../utils/scheduler");

/**
 * Indexes future routines by whole-second epoch timestamp.
 * @param {Array<object>} routines
 * @param {Date} now
 * @return {Map<number, string>}
 */
function indexFutureRoutines(routines, now) {
  const indexed = new Map();
  if (!Array.isArray(routines)) return indexed;
  for (const routine of routines) {
    const stamp = routine && routine.time_stamp;
    if (!stamp || typeof stamp.toDate !== "function") continue;
    const routineTime = stamp.toDate();
    if (routineTime <= now) continue;
    const sec = Math.floor(routineTime.getTime() / 1000);
    indexed.set(sec, String(routine.description || ""));
  }
  return indexed;
}

exports.onRoutineWrite = onDocumentWritten("children/{childId}",
    async (event) => {
      if (!event.data) return;

      const childId = event.params.childId;
      const beforeData = event.data.before.exists ?
        event.data.before.data() :
        null;
      const newData = event.data.after.exists ?
        event.data.after.data() :
        null;

      const now = new Date();
      const beforeMap = indexFutureRoutines(
          beforeData && beforeData.routines,
          now,
      );
      const afterMap = indexFutureRoutines(
          newData && newData.routines,
          now,
      );

      if (beforeMap.size === 0 && afterMap.size === 0) return;

      const {projectId, location, queueName, functionUrl} =
        getSchedulingConfig();

      for (const [prevSec, prevDesc] of beforeMap.entries()) {
        const nextDesc = afterMap.get(prevSec);
        if (nextDesc === undefined || nextDesc !== prevDesc) {
          const oldTaskId = `rout_${childId}_${prevSec}`;
          await deleteTask(projectId, location, queueName, oldTaskId);
        }
      }

      for (const [scheduleTimeSeconds, description] of afterMap.entries()) {
        const taskId = `rout_${childId}_${scheduleTimeSeconds}`;
        try {
          await scheduleTask(
              projectId,
              location,
              queueName,
              functionUrl,
              {
                type: "routine",
                childId,
                timestamp: scheduleTimeSeconds,
                description,
              },
              scheduleTimeSeconds,
              taskId,
          );
          logger.info("Scheduled routine notification", {childId});
        } catch (error) {
          logger.error("Failed to schedule routine", {childId, error});
        }
      }
    });
