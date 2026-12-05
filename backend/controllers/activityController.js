const activityModel = require("../models/activityModel");
const activityRequestModel = require("../models/activityRequestModel");
const notificationModel = require("../models/notificationModel");
const userModel = require("../models/userModel");
const chatModel = require("../models/chatModel");
const jwt = require("jsonwebtoken");

const VALID_SPORT_TYPES = [
  "Futsal",
  "Cricket",
  "Basketball",
  "Football",
  "Volleyball",
  "Trekking/Hiking",
  "Other",
];

const createActivity = async (req, res) => {
  try {
    const creatorId = parseInt(req.user.userId, 10);
    const {
      title,
      sportType,
      activityDate,
      activityTime,
      location,
      playersNeeded,
      description,
    } = req.body;

    // Validation 1: Required fields
    if (
      !title ||
      !sportType ||
      !activityDate ||
      !activityTime ||
      !location ||
      playersNeeded === undefined ||
      playersNeeded === null
    ) {
      return res.status(400).json({
        message: "Title, sport type, date, time, location, and players needed are required.",
      });
    }

    // Validation 2: Sport type
    if (!VALID_SPORT_TYPES.includes(sportType.trim())) {
      return res.status(400).json({
        message: `Invalid sport type. Allowed types: ${VALID_SPORT_TYPES.join(", ")}`,
      });
    }

    // Validation 3: playersNeeded must be a positive integer
    const parsedPlayers = parseInt(playersNeeded, 10);
    if (isNaN(parsedPlayers) || parsedPlayers <= 0) {
      return res.status(400).json({
        message: "Number of players needed must be a positive number greater than 0.",
      });
    }

    // Validation 4: Valid date format (YYYY-MM-DD)
    const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
    if (!dateRegex.test(activityDate)) {
      return res.status(400).json({
        message: "Invalid activity date format. Expected YYYY-MM-DD.",
      });
    }

    const parsedDate = new Date(activityDate);
    if (isNaN(parsedDate.getTime())) {
      return res.status(400).json({
        message: "Invalid date value.",
      });
    }

    // Validation 5: Valid time format (HH:MM or HH:MM:SS)
    const timeRegex = /^([01]\d|2[0-3]):([0-5]\d)(:([0-5]\d))?$/;
    const timeMatch = activityTime.trim().match(timeRegex);
    if (!timeMatch) {
      return res.status(400).json({
        message: "Invalid time format. Expected 24-hour time e.g. 18:30 or 18:30:00.",
      });
    }

    // Normalize time to HH:MM:SS for MySQL TIME column
    const normalizedTime = timeMatch[3]
      ? activityTime.trim()
      : `${activityTime.trim()}:00`;

    const activityId = await activityModel.createActivity({
      creatorId,
      title: title.trim(),
      sportType: sportType.trim(),
      activityDate,
      activityTime: normalizedTime,
      location: location.trim(),
      playersNeeded: parsedPlayers,
      description: description ? description.trim() : null,
    });

    const newActivity = await activityModel.getActivityById(activityId);

    res.status(201).json({
      message: "Sports activity created successfully",
      activity: newActivity,
    });
  } catch (error) {
    console.error("Error creating activity:", error);
    res.status(500).json({
      message: "Failed to create sports activity",
    });
  }
};

const getActivities = async (req, res) => {
  try {
    const { sport } = req.query;

    // Optional user identification from token if supplied
    let currentUserId = null;
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith("Bearer ")) {
      try {
        const token = authHeader.split(" ")[1];
        const decoded = jwt.verify(
          token,
          process.env.JWT_SECRET || "default_jwt_secret_playnepal"
        );
        currentUserId = decoded.userId;
      } catch (_) {
        // Token invalid/expired - treat as unauthenticated
      }
    }

    const activities = await activityModel.getActivities({
      sport,
      currentUserId,
    });

    res.json({ activities });
  } catch (error) {
    console.error("Error fetching activities:", error);
    res.status(500).json({
      message: "Failed to fetch activities",
    });
  }
};

const requestToJoin = async (req, res) => {
  try {
    const activityId = parseInt(req.params.id, 10);
    const userId = parseInt(req.user.userId, 10);

    if (isNaN(activityId)) {
      return res.status(400).json({ message: "Invalid activity ID" });
    }

    const activity = await activityModel.getActivityById(activityId);
    if (!activity) {
      return res.status(404).json({ message: "Activity not found" });
    }

    // Validation: Creator cannot join their own activity
    if (activity.creator_id === userId) {
      return res.status(400).json({
        message: "You are the organizer of this activity.",
      });
    }

    // Validation: Activity must be open
    if (activity.status !== "open") {
      return res.status(400).json({
        message: "This activity is no longer open for new requests.",
      });
    }

    // Validation: Check if already full
    const acceptedCount = await activityRequestModel.countAcceptedPlayers(activityId);
    if (acceptedCount >= activity.players_needed) {
      return res.status(400).json({
        message: "This activity has already reached its required player limit.",
      });
    }

    // Validation: Check if user already requested
    const existing = await activityRequestModel.getRequestByActivityAndUser(activityId, userId);
    if (existing) {
      if (existing.status === "accepted") {
        return res.status(409).json({ message: "You have already joined this activity." });
      }
      if (existing.status === "pending") {
        return res.status(409).json({ message: "Your join request is already pending approval." });
      }
      return res.status(409).json({ message: "Your previous request was declined." });
    }

    const requestId = await activityRequestModel.createRequest(activityId, userId);

    // Notify activity creator
    try {
      const applicant = await userModel.findUserById(userId);
      const applicantName = applicant ? applicant.full_name : "A player";
      await notificationModel.createNotification({
        recipientType: "user",
        recipientId: activity.creator_id,
        title: "New Match Join Request",
        message: `${applicantName} requested to join your match '${activity.title}'.`,
        type: "match_requested",
        referenceId: activityId,
      });
    } catch (notifErr) {
      console.error("Failed to notify organizer of match request:", notifErr);
    }

    res.status(201).json({
      message: "Join request submitted successfully. Waiting for organizer approval.",
      requestId,
      status: "pending",
    });
  } catch (error) {
    console.error("Error submitting join request:", error);
    res.status(500).json({ message: "Failed to submit join request" });
  }
};

const getActivityRequests = async (req, res) => {
  try {
    const activityId = parseInt(req.params.id, 10);
    const userId = parseInt(req.user.userId, 10);

    if (isNaN(activityId)) {
      return res.status(400).json({ message: "Invalid activity ID" });
    }

    const activity = await activityModel.getActivityById(activityId);
    if (!activity) {
      return res.status(404).json({ message: "Activity not found" });
    }

    // Only creator can view applicant requests
    if (activity.creator_id !== userId) {
      return res.status(403).json({
        message: "Forbidden. Only the organizer can view join requests.",
      });
    }

    const requests = await activityRequestModel.getRequestsByActivity(activityId);
    res.json({ requests });
  } catch (error) {
    console.error("Error fetching activity requests:", error);
    res.status(500).json({ message: "Failed to fetch join requests" });
  }
};

const respondToRequest = async (req, res) => {
  try {
    const activityId = parseInt(req.params.id, 10);
    const requestId = parseInt(req.params.requestId, 10);
    const userId = parseInt(req.user.userId, 10);
    const { status } = req.body;

    if (isNaN(activityId) || isNaN(requestId)) {
      return res.status(400).json({ message: "Invalid activity or request ID" });
    }

    if (!["accepted", "rejected"].includes(status)) {
      return res.status(400).json({
        message: "Status must be either 'accepted' or 'rejected'",
      });
    }

    const activity = await activityModel.getActivityById(activityId);
    if (!activity) {
      return res.status(404).json({ message: "Activity not found" });
    }

    // Only creator can approve or decline
    if (activity.creator_id !== userId) {
      return res.status(403).json({
        message: "Forbidden. Only the organizer can manage join requests.",
      });
    }

    const request = await activityRequestModel.getRequestById(requestId);
    if (!request || request.activity_id !== activityId) {
      return res.status(404).json({ message: "Join request not found" });
    }

    const updated = await activityRequestModel.updateRequestStatus(requestId, status);

    let chatGroup = null;
    if (status === "accepted") {
      try {
        chatGroup = await chatModel.ensureGroupAndAddMember({
          activityId,
          activityTitle: activity.title,
          hostId: activity.creator_id,
          playerId: request.user_id,
          playerName: request.full_name,
        });
      } catch (chatErr) {
        console.error("Failed to create/add member to match chat group:", chatErr);
      }
    }

    // Notify player that request was accepted or declined
    try {
      const isAccepted = status === "accepted";
      await notificationModel.createNotification({
        recipientType: "user",
        recipientId: request.user_id,
        title: `Match Request ${isAccepted ? "Accepted 🎉" : "Declined"}`,
        message: isAccepted
          ? `Your request to join '${activity.title}' was accepted! You have been added to the match group chat.`
          : `Your request to join '${activity.title}' has been declined by the organizer.`,
        type: isAccepted ? "match_accepted" : "match_rejected",
        referenceId: activityId,
      });
    } catch (notifErr) {
      console.error("Failed to notify user of match request status:", notifErr);
    }

    res.json({
      message: `Join request ${status} successfully`,
      request: updated,
      chatGroupId: chatGroup ? chatGroup.group_id : null,
    });
  } catch (error) {
    console.error("Error responding to join request:", error);
    res.status(500).json({ message: "Failed to update request status" });
  }
};

module.exports = {
  createActivity,
  getActivities,
  requestToJoin,
  getActivityRequests,
  respondToRequest,
};
