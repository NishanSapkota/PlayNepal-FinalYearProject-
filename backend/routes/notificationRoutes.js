const express = require("express");
const {
  getUserNotifications,
  getOwnerNotifications,
  markNotificationRead,
  markAllRead,
  getUnreadCount,
} = require("../controllers/notificationController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

router.use(authMiddleware);

router.get("/", getUserNotifications);
router.get("/owner", getOwnerNotifications);
router.put("/:id/read", markNotificationRead);
router.put("/read-all", markAllRead);
router.get("/unread-count", getUnreadCount);

module.exports = router;
