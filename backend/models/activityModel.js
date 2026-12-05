const db = require("../config/db");

/**
 * Model for sports activities in the activities table.
 */

const createActivity = async ({
  creatorId,
  title,
  sportType,
  activityDate,
  activityTime,
  location,
  playersNeeded,
  description,
}) => {
  const [result] = await db.execute(
    `INSERT INTO activities
     (creator_id, title, sport_type, activity_date, activity_time, location, players_needed, description, status)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'open')`,
    [
      creatorId,
      title.trim(),
      sportType.trim(),
      activityDate,
      activityTime,
      location.trim(),
      playersNeeded,
      description ? description.trim() : null,
    ]
  );

  return result.insertId;
};

const getActivityById = async (activityId) => {
  const [rows] = await db.execute(
    `SELECT a.activity_id, a.creator_id, a.title, a.sport_type,
            DATE_FORMAT(a.activity_date, '%Y-%m-%d') as activity_date,
            a.activity_time, a.location, a.players_needed, a.description,
            a.status, a.created_at,
            u.full_name AS creator_name, u.email AS creator_email, u.phone AS creator_phone
     FROM activities a
     JOIN users u ON a.creator_id = u.user_id
     WHERE a.activity_id = ?`,
    [activityId]
  );

  return rows[0] || null;
};

const getActivities = async ({ sport, currentUserId } = {}) => {
  let query = `
    SELECT a.activity_id, a.creator_id, a.title, a.sport_type,
           DATE_FORMAT(a.activity_date, '%Y-%m-%d') as activity_date,
           a.activity_time, a.location, a.players_needed, a.description,
           a.status, a.created_at,
           u.full_name AS creator_name, u.phone AS creator_phone,
           (SELECT COUNT(*) FROM activity_requests ar WHERE ar.activity_id = a.activity_id AND ar.status = 'accepted') AS accepted_players_count,
           (SELECT COUNT(*) FROM activity_requests ar WHERE ar.activity_id = a.activity_id AND ar.status = 'pending') AS pending_requests_count,
           (SELECT cg.group_id FROM chat_groups cg WHERE cg.activity_id = a.activity_id LIMIT 1) AS chat_group_id
  `;

  const params = [];

  if (currentUserId) {
    query += `,
      (SELECT ar.status FROM activity_requests ar WHERE ar.activity_id = a.activity_id AND ar.user_id = ?) AS my_request_status
    `;
    params.push(currentUserId);
  } else {
    query += `, NULL AS my_request_status `;
  }

  query += `
    FROM activities a
    JOIN users u ON a.creator_id = u.user_id
    WHERE a.status = 'open'
  `;

  if (sport && sport.trim() && sport.toLowerCase() !== "all") {
    query += ` AND LOWER(a.sport_type) = LOWER(?)`;
    params.push(sport.trim());
  }

  query += ` ORDER BY a.created_at DESC, a.activity_date ASC`;

  const [rows] = await db.execute(query, params);
  return rows;
};

module.exports = {
  createActivity,
  getActivityById,
  getActivities,
};
