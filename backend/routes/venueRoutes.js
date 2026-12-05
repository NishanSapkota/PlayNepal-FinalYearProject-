const express = require("express");
const {
  listVenues,
  getVenueDetails,
  createVenue,
  updateVenue,
  deleteVenue,
  addCourt,
  getMyVenues,
} = require("../controllers/venueController");
const authMiddleware = require("../middleware/authMiddleware");
const roleMiddleware = require("../middleware/roleMiddleware");
const upload = require("../middleware/uploadMiddleware");

const router = express.Router();

// Public / Mobile Discovery
router.get("/", listVenues);
router.get("/mine", authMiddleware, roleMiddleware(["venue_owner", "admin"]), getMyVenues);
router.get("/:id", getVenueDetails);

// Management routes (Venue Owner or Admin)
router.post(
  "/",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  upload.single("image"),
  createVenue
);

router.put(
  "/:id",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  upload.single("image"),
  updateVenue
);

router.delete(
  "/:id",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  deleteVenue
);

router.post(
  "/:id/courts",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  addCourt
);

module.exports = router;
