const db = require("../config/db");

const createNotification = async ({
  recipientType,
  recipientId,
  title,
  message,
  type,
  referenceId,
}) => {
  const [result] = await db.execute(
    `INSERT INTO notifications (recipient_type, recipient_id, title, message, type, reference_id, is_read)
     VALUES (?, ?, ?, ?, ?, ?, 0)`,
    [
      recipientType, // 'user' | 'venue_owner' | 'admin'
      recipientId,
      title.trim(),
      message.trim(),
      type,
      referenceId || null,
    ]
  );
  return result.insertId;
};

const getNotificationsForUser = async (userId) => {
  const [rows] = await db.execute(
    `SELECT * FROM notifications 
     WHERE recipient_type = 'user' AND recipient_id = ?
     ORDER BY created_at DESC LIMIT 50`,
    [userId]
  );
  return rows;
};

const getNotificationsForOwner = async (ownerId) => {
  const [rows] = await db.execute(
    `SELECT * FROM notifications 
     WHERE recipient_type = 'venue_owner' AND recipient_id = ?
     ORDER BY created_at DESC LIMIT 50`,
    [ownerId]
  );
  return rows;
};

const markAsRead = async (notificationId, recipientType, recipientId) => {
  await db.execute(
    `UPDATE notifications SET is_read = 1 
     WHERE notification_id = ? AND recipient_type = ? AND recipient_id = ?`,
    [notificationId, recipientType, recipientId]
  );
  return true;
};

const markAllAsRead = async (recipientType, recipientId) => {
  await db.execute(
    `UPDATE notifications SET is_read = 1 
     WHERE recipient_type = ? AND recipient_id = ?`,
    [recipientType, recipientId]
  );
  return true;
};

const getUnreadCount = async (recipientType, recipientId) => {
  const [[result]] = await db.execute(
    `SELECT COUNT(*) AS count FROM notifications 
     WHERE recipient_type = ? AND recipient_id = ? AND is_read = 0`,
    [recipientType, recipientId]
  );
  return result.count || 0;
};

module.exports = {
  createNotification,
  getNotificationsForUser,
  getNotificationsForOwner,
  markAsRead,
  markAllAsRead,
  getUnreadCount,
};
