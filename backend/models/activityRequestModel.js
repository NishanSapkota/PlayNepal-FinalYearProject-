const db = require("../config/db");

/**
 * Model for activity join requests in the activity_requests table.
 */

const createRequest = async (activityId, userId) => {
  const [result] = await db.execute(
    `INSERT INTO activity_requests (activity_id, user_id, status)
     VALUES (?, ?, 'pending')`,
    [activityId, userId]
  );
  return result.insertId;
};

const getRequestByActivityAndUser = async (activityId, userId) => {
  const [rows] = await db.execute(
    `SELECT request_id, activity_id, user_id, status, created_at, updated_at
     FROM activity_requests
     WHERE activity_id = ? AND user_id = ?`,
    [activityId, userId]
  );
  return rows[0] || null;
};

const getRequestById = async (requestId) => {
  const [rows] = await db.execute(
    `SELECT r.request_id, r.activity_id, r.user_id, r.status, r.created_at,
            a.creator_id, a.title AS activity_title, a.players_needed,
            u.full_name, u.email, u.phone
     FROM activity_requests r
     JOIN activities a ON r.activity_id = a.activity_id
     JOIN users u ON r.user_id = u.user_id
     WHERE r.request_id = ?`,
    [requestId]
  );
  return rows[0] || null;
};

const getRequestsByActivity = async (activityId) => {
  const [rows] = await db.execute(
    `SELECT r.request_id, r.activity_id, r.user_id, r.status, r.created_at, r.updated_at,
            u.full_name, u.email, u.phone
     FROM activity_requests r
     JOIN users u ON r.user_id = u.user_id
     WHERE r.activity_id = ?
     ORDER BY r.created_at DESC`,
    [activityId]
  );
  return rows;
};

const updateRequestStatus = async (requestId, status) => {
  await db.execute(
    `UPDATE activity_requests
     SET status = ?
     WHERE request_id = ?`,
    [status, requestId]
  );
  return getRequestById(requestId);
};

const countAcceptedPlayers = async (activityId) => {
  const [rows] = await db.execute(
    `SELECT COUNT(*) AS count
     FROM activity_requests
     WHERE activity_id = ? AND status = 'accepted'`,
    [activityId]
  );
  return rows[0]?.count || 0;
};

const countPendingRequests = async (activityId) => {
  const [rows] = await db.execute(
    `SELECT COUNT(*) AS count
     FROM activity_requests
     WHERE activity_id = ? AND status = 'pending'`,
    [activityId]
  );
  return rows[0]?.count || 0;
};

module.exports = {
  createRequest,
  getRequestByActivityAndUser,
  getRequestById,
  getRequestsByActivity,
  updateRequestStatus,
  countAcceptedPlayers,
  countPendingRequests,
};
