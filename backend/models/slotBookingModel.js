const db = require("../config/db");

const generateSlots = async ({ courtId, slotDate, startHour = 6, endHour = 22 }) => {
  const generated = [];
  for (let h = startHour; h < endHour; h++) {
    const startTime = `${h.toString().padStart(2, "0")}:00:00`;
    const endTime = `${(h + 1).toString().padStart(2, "0")}:00:00`;

    const [res] = await db.execute(
      `INSERT IGNORE INTO time_slots (court_id, slot_date, start_time, end_time, is_available)
       VALUES (?, ?, ?, ?, 1)`,
      [courtId, slotDate, startTime, endTime]
    );

    if (res.affectedRows > 0) {
      generated.push({ slotId: res.insertId, startTime, endTime });
    }
  }
  return generated;
};

const getSlotsByCourtAndDate = async (courtId, slotDate) => {
  const [rows] = await db.execute(
    `SELECT ts.*, b.booking_id, b.user_id AS booked_by_user_id, u.full_name AS booked_by_name
     FROM time_slots ts
     LEFT JOIN bookings b ON ts.slot_id = b.slot_id AND b.status = 'confirmed'
     LEFT JOIN users u ON b.user_id = u.user_id
     WHERE ts.court_id = ? AND ts.slot_date = ?
     ORDER BY ts.start_time ASC`,
    [courtId, slotDate]
  );
  return rows;
};

const getSlotById = async (slotId) => {
  const [rows] = await db.execute(
    `SELECT ts.*, c.name AS court_name, c.sport_type, c.price_per_hour, c.venue_id, v.name AS venue_name
     FROM time_slots ts
     JOIN courts c ON ts.court_id = c.court_id
     JOIN venues v ON c.venue_id = v.venue_id
     WHERE ts.slot_id = ?`,
    [slotId]
  );
  return rows[0] || null;
};

const createBooking = async ({
  slotId,
  userId,
  totalAmount,
  transactionId = null,
  paymentMethod = "esewa",
  paymentStatus = "paid",
}) => {
  // Check if slot is available
  const [slotRows] = await db.execute(
    "SELECT * FROM time_slots WHERE slot_id = ? FOR UPDATE",
    [slotId]
  );

  if (!slotRows[0]) {
    throw new Error("Time slot not found");
  }

  if (slotRows[0].is_available !== 1) {
    throw new Error("This time slot is already booked");
  }

  // Update slot availability
  await db.execute(
    "UPDATE time_slots SET is_available = 0 WHERE slot_id = ?",
    [slotId]
  );

  // Insert booking
  const [bookingRes] = await db.execute(
    `INSERT INTO bookings (slot_id, user_id, status, total_amount, payment_status, payment_method, transaction_id)
     VALUES (?, ?, 'confirmed', ?, ?, ?, ?)`,
    [
      slotId,
      userId,
      totalAmount || 0.0,
      paymentStatus,
      paymentMethod,
      transactionId,
    ]
  );

  return bookingRes.insertId;
};

const getUserBookings = async (userId) => {
  const [rows] = await db.execute(
    `SELECT 
      b.booking_id, b.status, b.total_amount, b.created_at,
      b.payment_status, b.payment_method, b.transaction_id,
      ts.slot_id, ts.slot_date, ts.start_time, ts.end_time,
      c.name AS court_name, c.sport_type,
      v.venue_id, v.name AS venue_name, v.location AS venue_location, v.contact AS venue_contact, v.image_url AS venue_image
     FROM bookings b
     JOIN time_slots ts ON b.slot_id = ts.slot_id
     JOIN courts c ON ts.court_id = c.court_id
     JOIN venues v ON c.venue_id = v.venue_id
     WHERE b.user_id = ?
     ORDER BY ts.slot_date DESC, ts.start_time DESC`,
    [userId]
  );
  return rows;
};

const getVenueBookings = async (venueId) => {
  const [rows] = await db.execute(
    `SELECT 
      b.booking_id, b.status, b.total_amount, b.created_at,
      b.payment_status, b.payment_method, b.transaction_id,
      ts.slot_id, ts.slot_date, ts.start_time, ts.end_time,
      c.court_id, c.name AS court_name, c.sport_type,
      u.user_id, u.full_name AS customer_name, u.email AS customer_email, u.phone AS customer_phone
     FROM bookings b
     JOIN time_slots ts ON b.slot_id = ts.slot_id
     JOIN courts c ON ts.court_id = c.court_id
     JOIN users u ON b.user_id = u.user_id
     WHERE c.venue_id = ?
     ORDER BY ts.slot_date DESC, ts.start_time DESC`,
    [venueId]
  );
  return rows;
};

const cancelBooking = async (bookingId, userId, isOwnerOrAdmin = false) => {
  let query = "SELECT * FROM bookings WHERE booking_id = ?";
  const params = [bookingId];
  if (!isOwnerOrAdmin) {
    query += " AND user_id = ?";
    params.push(userId);
  }

  const [rows] = await db.execute(query, params);
  if (!rows[0]) {
    throw new Error("Booking not found or unauthorized");
  }

  const slotId = rows[0].slot_id;

  await db.execute(
    "UPDATE bookings SET status = 'cancelled' WHERE booking_id = ?",
    [bookingId]
  );

  await db.execute(
    "UPDATE time_slots SET is_available = 1 WHERE slot_id = ?",
    [slotId]
  );

  return true;
};

module.exports = {
  generateSlots,
  getSlotsByCourtAndDate,
  getSlotById,
  createBooking,
  getUserBookings,
  getVenueBookings,
  cancelBooking,
};
