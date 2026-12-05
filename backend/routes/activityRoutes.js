const express = require("express");
const {
  createActivity,
  getActivities,
  requestToJoin,
  getActivityRequests,
  respondToRequest,
} = require("../controllers/activityController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

// Route to list activities (supports ?sport= filter query)
router.get("/", getActivities);

// Protected route to create activity
router.post("/", authMiddleware, createActivity);

// Protected route to request to join an activity
router.post("/:id/join", authMiddleware, requestToJoin);

// Protected routes for activity creator to view and respond to join requests
router.get("/:id/requests", authMiddleware, getActivityRequests);
router.put("/:id/requests/:requestId", authMiddleware, respondToRequest);

module.exports = router;
