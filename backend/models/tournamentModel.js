const db = require("../config/db");

const createTournament = async ({
  creatorType,
  creatorId,
  venueId,
  name,
  sportType,
  location,
  tournamentDate,
  entryFee,
  esewaPhone,
  regDeadline,
  description,
  bannerUrl,
  maxTeams,
}) => {
  const [result] = await db.execute(
    `INSERT INTO tournaments
     (creator_type, creator_id, venue_id, name, sport_type, location, tournament_date, entry_fee, esewa_phone, reg_deadline, description, banner_url, max_teams, status)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'upcoming')`,
    [
      creatorType || "venue_owner",
      creatorId,
      venueId || null,
      name.trim(),
      sportType.trim(),
      location.trim(),
      tournamentDate,
      entryFee || 0.0,
      esewaPhone ? esewaPhone.trim() : "9765833867",
      regDeadline,
      description || null,
      bannerUrl || null,
      maxTeams || 16,
    ]
  );
  return result.insertId;
};

const getTournaments = async ({ sport, status, search, userId }) => {
  let query = `
    SELECT 
      t.*,
      v.name AS venue_name,
      v.contact AS venue_contact,
      COUNT(tr.registration_id) AS registered_teams_count,
      ${userId ? "MAX(CASE WHEN tr.user_id = ? THEN tr.status ELSE NULL END)" : "NULL"} AS my_registration_status
    FROM tournaments t
    LEFT JOIN venues v ON t.venue_id = v.venue_id
    LEFT JOIN tournament_registrations tr ON t.tournament_id = tr.tournament_id AND tr.status != 'cancelled'
    WHERE 1=1
  `;

  const params = [];
  if (userId) params.push(userId);

  if (sport && sport.toLowerCase() !== "all") {
    query += " AND LOWER(t.sport_type) = LOWER(?)";
    params.push(sport);
  }

  if (status && status.toLowerCase() !== "all") {
    query += " AND t.status = ?";
    params.push(status);
  }

  if (search) {
    query += " AND (t.name LIKE ? OR t.location LIKE ? OR t.description LIKE ?)";
    const term = `%${search}%`;
    params.push(term, term, term);
  }

  query += `
    GROUP BY t.tournament_id
    ORDER BY t.tournament_date ASC, t.created_at DESC
  `;

  const [rows] = await db.execute(query, params);
  return rows;
};

const getTournamentById = async (tournamentId, userId) => {
  let query = `
    SELECT 
      t.*,
      v.name AS venue_name,
      v.contact AS venue_contact,
      v.image_url AS venue_image,
      COUNT(tr.registration_id) AS registered_teams_count,
      ${userId ? "MAX(CASE WHEN tr.user_id = ? THEN tr.status ELSE NULL END)" : "NULL"} AS my_registration_status
    FROM tournaments t
    LEFT JOIN venues v ON t.venue_id = v.venue_id
    LEFT JOIN tournament_registrations tr ON t.tournament_id = tr.tournament_id AND tr.status != 'cancelled'
    WHERE t.tournament_id = ?
    GROUP BY t.tournament_id
  `;

  const params = userId ? [userId, tournamentId] : [tournamentId];
  const [rows] = await db.execute(query, params);
  return rows[0] || null;
};

const updateTournament = async (tournamentId, data) => {
  const fields = [];
  const params = [];

  const allowed = [
    "name",
    "sport_type",
    "location",
    "tournament_date",
    "entry_fee",
    "esewa_phone",
    "reg_deadline",
    "description",
    "banner_url",
    "max_teams",
    "status",
    "venue_id",
  ];

  for (const key of allowed) {
    if (data[key] !== undefined) {
      fields.push(`${key} = ?`);
      params.push(data[key]);
    }
  }

  if (fields.length === 0) return null;

  params.push(tournamentId);
  await db.execute(`UPDATE tournaments SET ${fields.join(", ")} WHERE tournament_id = ?`, params);
  return getTournamentById(tournamentId);
};

const deleteTournament = async (tournamentId) => {
  const [result] = await db.execute("DELETE FROM tournaments WHERE tournament_id = ?", [tournamentId]);
  return result.affectedRows > 0;
};

const registerTeam = async ({
  tournamentId,
  userId,
  teamName,
  contactPhone,
  transactionId = null,
  paymentMethod = "esewa",
  paymentStatus = "paid",
  amountPaid = 0.0,
}) => {
  const [result] = await db.execute(
    `INSERT INTO tournament_registrations 
     (tournament_id, user_id, team_name, contact_phone, status, transaction_id, payment_method, payment_status, amount_paid)
     VALUES (?, ?, ?, ?, 'registered', ?, ?, ?, ?)`,
    [
      tournamentId,
      userId,
      teamName.trim(),
      contactPhone.trim(),
      transactionId,
      paymentMethod,
      paymentStatus,
      amountPaid,
    ]
  );
  return result.insertId;
};

const getUserTournamentRegistrations = async (userId) => {
  const [rows] = await db.execute(
    `SELECT 
       tr.registration_id, tr.tournament_id, tr.team_name, tr.contact_phone, tr.status, tr.registered_at,
       tr.payment_status, tr.payment_method, tr.transaction_id, tr.amount_paid,
       t.name AS tournament_name, t.sport_type, t.tournament_date, t.reg_deadline, t.location, t.entry_fee, t.esewa_phone, t.banner_url,
       t.status AS tournament_status
     FROM tournament_registrations tr
     JOIN tournaments t ON tr.tournament_id = t.tournament_id
     WHERE tr.user_id = ?
     ORDER BY tr.registered_at DESC`,
    [userId]
  );
  return rows;
};

const getRegistrationById = async (registrationId) => {
  const [rows] = await db.execute(
    `SELECT tr.*, t.name AS tournament_name, t.creator_type, t.creator_id, t.entry_fee
     FROM tournament_registrations tr
     JOIN tournaments t ON tr.tournament_id = t.tournament_id
     WHERE tr.registration_id = ?`,
    [registrationId]
  );
  return rows[0] || null;
};

const getTournamentRegistrations = async (tournamentId) => {
  const [rows] = await db.execute(
    `SELECT tr.*, u.full_name AS registered_by_name, u.email AS registered_by_email
     FROM tournament_registrations tr
     JOIN users u ON tr.user_id = u.user_id
     WHERE tr.tournament_id = ?
     ORDER BY tr.registered_at ASC`,
    [tournamentId]
  );
  return rows;
};

const updateRegistrationStatus = async (registrationId, status) => {
  await db.execute(
    "UPDATE tournament_registrations SET status = ? WHERE registration_id = ?",
    [status, registrationId]
  );
  const [rows] = await db.execute(
    "SELECT * FROM tournament_registrations WHERE registration_id = ?",
    [registrationId]
  );
  return rows[0] || null;
};

const getTournamentsByCreator = async (creatorType, creatorId) => {
  const [rows] = await db.execute(
    `SELECT t.*, COUNT(tr.registration_id) AS registered_teams_count
     FROM tournaments t
     LEFT JOIN tournament_registrations tr ON t.tournament_id = tr.tournament_id AND tr.status != 'cancelled'
     WHERE t.creator_type = ? AND t.creator_id = ?
     GROUP BY t.tournament_id
     ORDER BY t.created_at DESC`,
    [creatorType, creatorId]
  );
  return rows;
};

module.exports = {
  createTournament,
  getTournaments,
  getTournamentById,
  updateTournament,
  deleteTournament,
  registerTeam,
  getTournamentRegistrations,
  updateRegistrationStatus,
  getTournamentsByCreator,
  getUserTournamentRegistrations,
  getRegistrationById,
};
