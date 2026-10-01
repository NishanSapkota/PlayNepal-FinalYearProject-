const activityModel = require("../models/activityModel");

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
    const activities = await activityModel.getActivities();
    res.json({ activities });
  } catch (error) {
    console.error("Error fetching activities:", error);
    res.status(500).json({
      message: "Failed to fetch activities",
    });
  }
};

module.exports = {
  createActivity,
  getActivities,
};
