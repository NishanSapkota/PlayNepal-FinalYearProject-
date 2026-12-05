const db = require("../config/db");

const findAdminByEmail = async (email) => {
  const [rows] = await db.execute(
    "SELECT * FROM admins WHERE LOWER(email) = LOWER(?)",
    [email.trim()]
  );
  return rows[0] || null;
};

const findAdminById = async (adminId) => {
  const [rows] = await db.execute(
    "SELECT admin_id, full_name, email, role, created_at FROM admins WHERE admin_id = ?",
    [adminId]
  );
  return rows[0] || null;
};

const getSystemStats = async () => {
  const [[usersCount]] = await db.execute("SELECT COUNT(*) as count FROM users");
  const [[ownersCount]] = await db.execute("SELECT COUNT(*) as count FROM venue_owners");
  const [[venuesCount]] = await db.execute("SELECT COUNT(*) as count FROM venues");
  const [[courtsCount]] = await db.execute("SELECT COUNT(*) as count FROM courts");
  const [[tournamentsCount]] = await db.execute("SELECT COUNT(*) as count FROM tournaments");
  const [[bookingsCount]] = await db.execute("SELECT COUNT(*) as count FROM bookings");
  const [[activitiesCount]] = await db.execute("SELECT COUNT(*) as count FROM activities");

  return {
    totalUsers: usersCount.count,
    totalVenueOwners: ownersCount.count,
    totalVenues: venuesCount.count,
    totalCourts: courtsCount.count,
    totalTournaments: tournamentsCount.count,
    totalBookings: bookingsCount.count,
    totalActivities: activitiesCount.count,
  };
};

const getAllUsers = async () => {
  const [rows] = await db.execute(
    "SELECT user_id, full_name, email, phone, role, created_at FROM users ORDER BY created_at DESC"
  );
  return rows;
};

const updateUserRole = async (userId, role) => {
  await db.execute("UPDATE users SET role = ? WHERE user_id = ?", [role, userId]);
  const [rows] = await db.execute(
    "SELECT user_id, full_name, email, phone, role FROM users WHERE user_id = ?",
    [userId]
  );
  return rows[0] || null;
};

module.exports = {
  findAdminByEmail,
  findAdminById,
  getSystemStats,
  getAllUsers,
  updateUserRole,
};
