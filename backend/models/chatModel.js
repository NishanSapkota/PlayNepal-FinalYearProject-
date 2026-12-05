const db = require("../config/db");

/**
 * Model for match group chats (chat_groups, chat_group_members, chat_messages).
 */

const getGroupByActivityId = async (activityId) => {
  const [rows] = await db.execute(
    `SELECT g.group_id, g.activity_id, g.name, g.created_by, g.created_at,
            a.sport_type, DATE_FORMAT(a.activity_date, '%Y-%m-%d') AS activity_date,
            a.activity_time, a.location, a.creator_id
     FROM chat_groups g
     JOIN activities a ON g.activity_id = a.activity_id
     WHERE g.activity_id = ?`,
    [activityId]
  );
  return rows[0] || null;
};

const getGroupById = async (groupId) => {
  const [rows] = await db.execute(
    `SELECT g.group_id, g.activity_id, g.name, g.created_by, g.created_at,
            a.sport_type, DATE_FORMAT(a.activity_date, '%Y-%m-%d') AS activity_date,
            a.activity_time, a.location, a.creator_id
     FROM chat_groups g
     JOIN activities a ON g.activity_id = a.activity_id
     WHERE g.group_id = ?`,
    [groupId]
  );
  return rows[0] || null;
};

const isUserMember = async (groupId, userId) => {
  const [rows] = await db.execute(
    `SELECT member_id FROM chat_group_members WHERE group_id = ? AND user_id = ?`,
    [groupId, userId]
  );
  return rows.length > 0;
};

const ensureGroupAndAddMember = async ({
  activityId,
  activityTitle,
  hostId,
  playerId,
  playerName,
}) => {
  let group = await getGroupByActivityId(activityId);

  if (!group) {
    const [res] = await db.execute(
      `INSERT INTO chat_groups (activity_id, name, created_by)
       VALUES (?, ?, ?)`,
      [activityId, activityTitle, hostId]
    );
    const groupId = res.insertId;

    await db.execute(
      `INSERT IGNORE INTO chat_group_members (group_id, user_id, role)
       VALUES (?, ?, 'host')`,
      [groupId, hostId]
    );

    await db.execute(
      `INSERT INTO chat_messages (group_id, sender_id, message, message_type)
       VALUES (?, ?, ?, 'system')`,
      [
        groupId,
        hostId,
        `Match group created for '${activityTitle}'. Discuss timing, venue & gear here!`,
      ]
    );

    group = await getGroupById(groupId);
  }

  if (playerId) {
    const [insertMember] = await db.execute(
      `INSERT IGNORE INTO chat_group_members (group_id, user_id, role)
       VALUES (?, ?, 'member')`,
      [group.group_id, playerId]
    );

    if (insertMember.affectedRows > 0) {
      await db.execute(
        `INSERT INTO chat_messages (group_id, sender_id, message, message_type)
         VALUES (?, ?, ?, 'system')`,
        [
          group.group_id,
          playerId,
          `${playerName || "A player"} joined the match group!`,
        ]
      );
    }
  }

  return group;
};

const getUserGroups = async (userId) => {
  const [rows] = await db.execute(
    `SELECT g.group_id, g.activity_id, g.name, g.created_by, g.created_at,
            a.sport_type, DATE_FORMAT(a.activity_date, '%Y-%m-%d') AS activity_date,
            a.activity_time, a.location, a.creator_id,
            my_m.role AS my_role,
            (SELECT COUNT(*) FROM chat_group_members cgm WHERE cgm.group_id = g.group_id) AS member_count,
            (SELECT cm.message FROM chat_messages cm WHERE cm.group_id = g.group_id ORDER BY cm.message_id DESC LIMIT 1) AS last_message,
            (SELECT cm.message_type FROM chat_messages cm WHERE cm.group_id = g.group_id ORDER BY cm.message_id DESC LIMIT 1) AS last_message_type,
            (SELECT cm.created_at FROM chat_messages cm WHERE cm.group_id = g.group_id ORDER BY cm.message_id DESC LIMIT 1) AS last_message_at,
            (SELECT u.full_name FROM chat_messages cm JOIN users u ON cm.sender_id = u.user_id WHERE cm.group_id = g.group_id ORDER BY cm.message_id DESC LIMIT 1) AS last_sender_name
     FROM chat_groups g
     JOIN chat_group_members my_m ON g.group_id = my_m.group_id AND my_m.user_id = ?
     JOIN activities a ON g.activity_id = a.activity_id
     ORDER BY COALESCE(last_message_at, g.created_at) DESC`,
    [userId]
  );
  return rows;
};

const getGroupMembers = async (groupId) => {
  const [rows] = await db.execute(
    `SELECT cgm.member_id, cgm.user_id, cgm.role, cgm.joined_at,
            u.full_name, u.email, u.phone
     FROM chat_group_members cgm
     JOIN users u ON cgm.user_id = u.user_id
     WHERE cgm.group_id = ?
     ORDER BY FIELD(cgm.role, 'host', 'member'), cgm.joined_at ASC`,
    [groupId]
  );
  return rows;
};

const getMessages = async (groupId, afterId = 0) => {
  const [rows] = await db.execute(
    `SELECT cm.message_id, cm.group_id, cm.sender_id, cm.message, cm.message_type, cm.created_at,
            u.full_name AS sender_name
     FROM chat_messages cm
     JOIN users u ON cm.sender_id = u.user_id
     WHERE cm.group_id = ? AND cm.message_id > ?
     ORDER BY cm.message_id ASC`,
    [groupId, afterId]
  );
  return rows;
};

const createMessage = async ({
  groupId,
  senderId,
  message,
  messageType = "text",
}) => {
  const [result] = await db.execute(
    `INSERT INTO chat_messages (group_id, sender_id, message, message_type)
     VALUES (?, ?, ?, ?)`,
    [groupId, senderId, message, messageType]
  );

  const [rows] = await db.execute(
    `SELECT cm.message_id, cm.group_id, cm.sender_id, cm.message, cm.message_type, cm.created_at,
            u.full_name AS sender_name
     FROM chat_messages cm
     JOIN users u ON cm.sender_id = u.user_id
     WHERE cm.message_id = ?`,
    [result.insertId]
  );
  return rows[0];
};

module.exports = {
  getGroupByActivityId,
  getGroupById,
  isUserMember,
  ensureGroupAndAddMember,
  getUserGroups,
  getGroupMembers,
  getMessages,
  createMessage,
};
