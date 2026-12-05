const notificationModel = require("../models/notificationModel");

const getUserNotifications = async (req, res) => {
  try {
    const userId = parseInt(req.user.userId, 10);
    const notifications = await notificationModel.getNotificationsForUser(userId);
    const unreadCount = await notificationModel.getUnreadCount("user", userId);

    res.json({
      notifications,
      unreadCount,
    });
  } catch (error) {
    console.error("Get user notifications error:", error);
    res.status(500).json({ message: "Failed to fetch notifications" });
  }
};

const getOwnerNotifications = async (req, res) => {
  try {
    const ownerId = parseInt(req.user.ownerId, 10);
    const notifications = await notificationModel.getNotificationsForOwner(ownerId);
    const unreadCount = await notificationModel.getUnreadCount("venue_owner", ownerId);

    res.json({
      notifications,
      unreadCount,
    });
  } catch (error) {
    console.error("Get owner notifications error:", error);
    res.status(500).json({ message: "Failed to fetch notifications" });
  }
};

const markNotificationRead = async (req, res) => {
  try {
    const notificationId = parseInt(req.params.id, 10);
    const recipientType = req.user.role === "venue_owner" ? "venue_owner" : "user";
    const recipientId = req.user.role === "venue_owner" ? req.user.ownerId : req.user.userId;

    await notificationModel.markAsRead(notificationId, recipientType, recipientId);
    res.json({ message: "Notification marked as read" });
  } catch (error) {
    console.error("Mark read error:", error);
    res.status(500).json({ message: "Failed to update notification" });
  }
};

const markAllRead = async (req, res) => {
  try {
    const recipientType = req.user.role === "venue_owner" ? "venue_owner" : "user";
    const recipientId = req.user.role === "venue_owner" ? req.user.ownerId : req.user.userId;

    await notificationModel.markAllAsRead(recipientType, recipientId);
    res.json({ message: "All notifications marked as read" });
  } catch (error) {
    console.error("Mark all read error:", error);
    res.status(500).json({ message: "Failed to mark all as read" });
  }
};

const getUnreadCount = async (req, res) => {
  try {
    const recipientType = req.user.role === "venue_owner" ? "venue_owner" : "user";
    const recipientId = req.user.role === "venue_owner" ? req.user.ownerId : req.user.userId;

    const unreadCount = await notificationModel.getUnreadCount(recipientType, recipientId);
    res.json({ unreadCount });
  } catch (error) {
    console.error("Get unread count error:", error);
    res.status(500).json({ message: "Failed to get unread count" });
  }
};

module.exports = {
  getUserNotifications,
  getOwnerNotifications,
  markNotificationRead,
  markAllRead,
  getUnreadCount,
};
