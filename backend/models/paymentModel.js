const db = require("../config/db");

const createPayment = async ({
  transactionId,
  userId,
  paymentType,
  referenceId,
  amount,
  paymentMethod = "esewa",
  merchantPhone = "9765833867",
  esewaRefId = null,
  status = "completed",
}) => {
  const [result] = await db.execute(
    `INSERT INTO payments 
     (transaction_id, user_id, payment_type, reference_id, amount, payment_method, merchant_phone, esewa_ref_id, status)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      transactionId,
      userId,
      paymentType, // 'court_booking' | 'tournament_entry'
      referenceId,
      amount,
      paymentMethod,
      merchantPhone,
      esewaRefId || `ESEWA-${Date.now()}`,
      status,
    ]
  );
  return result.insertId;
};

const getPaymentByTransactionId = async (transactionId) => {
  const [rows] = await db.execute(
    `SELECT p.*, u.full_name AS payer_name, u.email AS payer_email, u.phone AS payer_phone
     FROM payments p
     JOIN users u ON p.user_id = u.user_id
     WHERE p.transaction_id = ?`,
    [transactionId]
  );
  return rows[0] || null;
};

const getReceiptDetails = async (transactionId) => {
  const payment = await getPaymentByTransactionId(transactionId);
  if (!payment) return null;

  let itemDetails = null;
  if (payment.payment_type === "court_booking") {
    const [bookingRows] = await db.execute(
      `SELECT b.*, ts.slot_date, ts.start_time, ts.end_time, c.name AS court_name, c.sport_type, v.name AS venue_name, v.location AS venue_location
       FROM bookings b
       JOIN time_slots ts ON b.slot_id = ts.slot_id
       JOIN courts c ON ts.court_id = c.court_id
       JOIN venues v ON c.venue_id = v.venue_id
       WHERE b.booking_id = ?`,
      [payment.reference_id]
    );
    itemDetails = bookingRows[0] || null;
  } else if (payment.payment_type === "tournament_entry") {
    const [tournRows] = await db.execute(
      `SELECT tr.*, t.name AS tournament_name, t.sport_type, t.tournament_date, t.location AS tournament_location
       FROM tournament_registrations tr
       JOIN tournaments t ON tr.tournament_id = t.tournament_id
       WHERE tr.registration_id = ?`,
      [payment.reference_id]
    );
    itemDetails = tournRows[0] || null;
  }

  return {
    payment,
    itemDetails,
  };
};

const getUserPayments = async (userId) => {
  const [rows] = await db.execute(
    `SELECT * FROM payments WHERE user_id = ? ORDER BY created_at DESC`,
    [userId]
  );
  return rows;
};

module.exports = {
  createPayment,
  getPaymentByTransactionId,
  getReceiptDetails,
  getUserPayments,
};
