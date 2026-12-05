const express = require("express");
const {
  getMyChatGroups,
  getGroupByActivity,
  getGroupDetails,
  getMessages,
  sendMessage,
} = require("../controllers/chatController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

// All chat endpoints require authentication
router.use(authMiddleware);

// List all match group chats the user belongs to
router.get("/my", getMyChatGroups);

// Get (or verify) group chat for a specific match activity
router.get("/activity/:activityId", getGroupByActivity);

// Get group info and members
router.get("/:groupId", getGroupDetails);

// Get messages (supports ?afterId= for polling)
router.get("/:groupId/messages", getMessages);

// Send a message to a match group
router.post("/:groupId/messages", sendMessage);

module.exports = router;
