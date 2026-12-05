const slotBookingModel = require("../models/slotBookingModel");
const venueModel = require("../models/venueModel");
const paymentModel = require("../models/paymentModel");
const notificationModel = require("../models/notificationModel");
const userModel = require("../models/userModel");

const getCourtSlots = async (req, res) => {
  try {
    const courtId = req.params.courtId;
    const date = req.query.date || new Date().toISOString().split("T")[0];

    const slots = await slotBookingModel.getSlotsByCourtAndDate(courtId, date);
    res.json({ slots, date });
  } catch (error) {
    console.error("Get court slots error:", error);
    res.status(500).json({ message: "Failed to fetch court slots" });
  }
};

const generateCourtSlots = async (req, res) => {
  try {
    const courtId = req.params.courtId;
    const { slotDate, startHour, endHour } = req.body;

    if (!slotDate) {
      return res.status(400).json({ message: "slotDate (YYYY-MM-DD) is required" });
    }

    const court = await venueModel.getCourtById(courtId);
    if (!court) {
      return res.status(404).json({ message: "Court not found" });
    }

    if (req.user.role !== "admin" && court.owner_id !== req.user.ownerId) {
      return res.status(403).json({ message: "Unauthorized to generate slots for this court" });
    }

    const generated = await slotBookingModel.generateSlots({
      courtId,
      slotDate,
      startHour: startHour ? parseInt(startHour) : 6,
      endHour: endHour ? parseInt(endHour) : 22,
    });

    res.status(201).json({
      message: `Generated ${generated.length} slots for ${slotDate}`,
      generated,
    });
  } catch (error) {
    console.error("Generate slots error:", error);
    res.status(500).json({ message: "Failed to generate slots" });
  }
};

const bookSlot = async (req, res) => {
  try {
    const { slotId } = req.body;
    const userId = req.user.userId;

    if (!slotId) {
      return res.status(400).json({ message: "slotId is required" });
    }

    const slot = await slotBookingModel.getSlotById(slotId);
    if (!slot) {
      return res.status(404).json({ message: "Slot not found" });
    }

    if (slot.is_available !== 1) {
      return res.status(409).json({ message: "This time slot is already booked" });
    }

    // Generate transaction ID for eSewa payment
    const timestamp = Date.now();
    const randomSuffix = Math.floor(1000 + Math.random() * 9000);
    const transactionId = req.body.transactionId || `PN-TXN-${timestamp}-${randomSuffix}`;
    const paymentMethod = req.body.paymentMethod || "esewa";

    const bookingId = await slotBookingModel.createBooking({
      slotId,
      userId,
      totalAmount: slot.price_per_hour,
      transactionId,
      paymentMethod,
      paymentStatus: "paid",
    });

    const venue = await venueModel.getVenueById(slot.venue_id);
    const merchantPhone =
      req.body.merchantPhone || (venue && venue.contact) || "9765833867";

    // Record formal payment in payments table
    await paymentModel.createPayment({
      transactionId,
      userId,
      paymentType: "court_booking",
      referenceId: bookingId,
      amount: slot.price_per_hour,
      paymentMethod,
      merchantPhone,
      esewaRefId: req.body.esewaRefId || `ESEWA-${timestamp}`,
      status: "completed",
    });

    // Notify venue owner
    try {
      const user = await userModel.findUserById(userId);
      const customerName = user ? user.full_name : "A player";

      if (venue && venue.owner_id) {
        await notificationModel.createNotification({
          recipientType: "venue_owner",
          recipientId: venue.owner_id,
          title: "New Court Booking (eSewa)",
          message: `${customerName} booked ${slot.court_name} at ${slot.venue_name} for ${slot.slot_date} (${slot.start_time.slice(0, 5)} - ${slot.end_time.slice(0, 5)}). Paid Rs. ${slot.price_per_hour} via eSewa (Txn: ${transactionId}).`,
          type: "booking_created",
          referenceId: bookingId,
        });
      }
    } catch (notifErr) {
      console.error("Failed to send notification to owner:", notifErr);
    }

    res.status(201).json({
      message: "Slot booked and paid successfully via eSewa!",
      bookingId,
      transactionId,
      details: {
        courtName: slot.court_name,
        venueName: slot.venue_name,
        date: slot.slot_date,
        time: `${slot.start_time} - ${slot.end_time}`,
        totalAmount: slot.price_per_hour,
        paymentMethod: "esewa",
        merchantPhone,
        paymentStatus: "paid",
      },
    });
  } catch (error) {
    console.error("Book slot error:", error);
    res.status(500).json({ message: error.message || "Failed to book slot" });
  }
};

const getMyBookings = async (req, res) => {
  try {
    const userId = req.user.userId;
    const bookings = await slotBookingModel.getUserBookings(userId);
    res.json({ bookings });
  } catch (error) {
    console.error("Get my bookings error:", error);
    res.status(500).json({ message: "Failed to fetch bookings" });
  }
};

const getVenueBookings = async (req, res) => {
  try {
    const venueId = req.params.venueId;
    const venue = await venueModel.getVenueById(venueId);

    if (!venue) {
      return res.status(404).json({ message: "Venue not found" });
    }

    if (req.user.role !== "admin" && venue.owner_id !== req.user.ownerId) {
      return res.status(403).json({ message: "Unauthorized to view bookings for this venue" });
    }

    const bookings = await slotBookingModel.getVenueBookings(venueId);
    res.json({ bookings });
  } catch (error) {
    console.error("Get venue bookings error:", error);
    res.status(500).json({ message: "Failed to fetch venue bookings" });
  }
};

const cancelBooking = async (req, res) => {
  try {
    const bookingId = req.params.id;
    const userId = req.user.userId;
    const isOwnerOrAdmin = req.user.role === "admin" || req.user.role === "venue_owner";

    await slotBookingModel.cancelBooking(bookingId, userId, isOwnerOrAdmin);
    res.json({ message: "Booking cancelled successfully" });
  } catch (error) {
    console.error("Cancel booking error:", error);
    res.status(500).json({ message: error.message || "Failed to cancel booking" });
  }
};

module.exports = {
  getCourtSlots,
  generateCourtSlots,
  bookSlot,
  getMyBookings,
  getVenueBookings,
  cancelBooking,
};
