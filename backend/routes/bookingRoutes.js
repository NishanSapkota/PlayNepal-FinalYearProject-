const express = require("express");
const {
  getCourtSlots,
  generateCourtSlots,
  bookSlot,
  getMyBookings,
  getVenueBookings,
  cancelBooking,
} = require("../controllers/bookingController");
const authMiddleware = require("../middleware/authMiddleware");
const roleMiddleware = require("../middleware/roleMiddleware");

const router = express.Router();

// Slot discovery
router.get("/courts/:courtId/slots", getCourtSlots);

// Generate slots (Venue owner / Admin)
router.post(
  "/courts/:courtId/slots/generate",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  generateCourtSlots
);

// Player slot booking
router.post("/", authMiddleware, bookSlot);
router.get("/my", authMiddleware, getMyBookings);
router.put("/:id/cancel", authMiddleware, cancelBooking);

// Venue Owner viewing bookings
router.get(
  "/venues/:venueId",
  authMiddleware,
  roleMiddleware(["venue_owner", "admin"]),
  getVenueBookings
);

module.exports = router;
