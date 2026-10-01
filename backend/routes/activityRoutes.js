const express = require("express");
const { createActivity, getActivities } = require("../controllers/activityController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

// Public route to list activities
router.get("/", getActivities);

// Protected route to create activity (must be logged in)
router.post("/", authMiddleware, createActivity);

module.exports = router;
