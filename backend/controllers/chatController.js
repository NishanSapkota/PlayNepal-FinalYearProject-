const chatModel = require("../models/chatModel");
const activityModel = require("../models/activityModel");
const activityRequestModel = require("../models/activityRequestModel");

const getMyChatGroups = async (req, res) => {
  try {
    const userId = parseInt(req.user.userId, 10);
    const groups = await chatModel.getUserGroups(userId);
    res.json({ groups });
  } catch (error) {
    console.error("Error fetching chat groups:", error);
    res.status(500).json({ message: "Failed to fetch match chat groups" });
  }
};

const getGroupByActivity = async (req, res) => {
  try {
    const activityId = parseInt(req.params.activityId, 10);
    const userId = parseInt(req.user.userId, 10);

    if (isNaN(activityId)) {
      return res.status(400).json({ message: "Invalid activity ID" });
    }

    const activity = await activityModel.getActivityById(activityId);
    if (!activity) {
      return res.status(404).json({ message: "Match activity not found" });
    }

    let group = await chatModel.getGroupByActivityId(activityId);

    // Check authorization: user must be creator or an accepted player
    const isHost = activity.creator_id === userId;
    const reqRecord = isHost
      ? null
      : await activityRequestModel.getRequestByActivityAndUser(activityId, userId);
    const isAcceptedPlayer = reqRecord && reqRecord.status === "accepted";

    if (!isHost && !isAcceptedPlayer) {
      return res.status(403).json({
        message: "Only the host and accepted players can access this match group chat.",
      });
    }

    if (!group) {
      const acceptedCount = await activityRequestModel.countAcceptedPlayers(activityId);
      if (acceptedCount === 0) {
        return res.status(404).json({
          message: "Group chat is created once at least one player request is accepted.",
        });
      }

      // Create/backfill group if accepted players exist
      const requests = await activityRequestModel.getRequestsByActivity(activityId);
      for (const r of requests) {
        if (r.status === "accepted") {
          group = await chatModel.ensureGroupAndAddMember({
            activityId,
            activityTitle: activity.title,
            hostId: activity.creator_id,
            playerId: r.user_id,
            playerName: r.full_name,
          });
        }
      }
    }

    const members = await chatModel.getGroupMembers(group.group_id);
    res.json({ group, members });
  } catch (error) {
    console.error("Error fetching activity chat group:", error);
    res.status(500).json({ message: "Failed to load match group chat" });
  }
};

const getGroupDetails = async (req, res) => {
  try {
    const groupId = parseInt(req.params.groupId, 10);
    const userId = parseInt(req.user.userId, 10);

    if (isNaN(groupId)) {
      return res.status(400).json({ message: "Invalid group ID" });
    }

    const group = await chatModel.getGroupById(groupId);
    if (!group) {
      return res.status(404).json({ message: "Chat group not found" });
    }

    const isMember = await chatModel.isUserMember(groupId, userId);
    if (!isMember) {
      return res.status(403).json({ message: "You are not a member of this match group." });
    }

    const members = await chatModel.getGroupMembers(groupId);
    res.json({ group, members });
  } catch (error) {
    console.error("Error fetching group details:", error);
    res.status(500).json({ message: "Failed to load group details" });
  }
};

const getMessages = async (req, res) => {
  try {
    const groupId = parseInt(req.params.groupId, 10);
    const userId = parseInt(req.user.userId, 10);
    const afterId = parseInt(req.query.afterId, 10) || 0;

    if (isNaN(groupId)) {
      return res.status(400).json({ message: "Invalid group ID" });
    }

    const isMember = await chatModel.isUserMember(groupId, userId);
    if (!isMember) {
      return res.status(403).json({ message: "You are not a member of this match group." });
    }

    const messages = await chatModel.getMessages(groupId, afterId);
    res.json({ messages });
  } catch (error) {
    console.error("Error fetching chat messages:", error);
    res.status(500).json({ message: "Failed to fetch messages" });
  }
};

const sendMessage = async (req, res) => {
  try {
    const groupId = parseInt(req.params.groupId, 10);
    const userId = parseInt(req.user.userId, 10);
    const { message } = req.body;

    if (isNaN(groupId)) {
      return res.status(400).json({ message: "Invalid group ID" });
    }

    if (!message || !message.toString().trim()) {
      return res.status(400).json({ message: "Message cannot be empty" });
    }

    const isMember = await chatModel.isUserMember(groupId, userId);
    if (!isMember) {
      return res.status(403).json({ message: "You are not a member of this match group." });
    }

    const created = await chatModel.createMessage({
      groupId,
      senderId: userId,
      message: message.toString().trim(),
      messageType: "text",
    });

    res.status(201).json({
      message: "Message sent",
      chatMessage: created,
    });
  } catch (error) {
    console.error("Error sending chat message:", error);
    res.status(500).json({ message: "Failed to send message" });
  }
};

module.exports = {
  getMyChatGroups,
  getGroupByActivity,
  getGroupDetails,
  getMessages,
  sendMessage,
};
