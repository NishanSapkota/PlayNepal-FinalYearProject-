const db = require("../config/db");

const createVenue = async ({
  ownerId,
  name,
  location,
  contact,
  openingTime,
  closingTime,
  imageUrl,
  description,
}) => {
  const [result] = await db.execute(
    `INSERT INTO venues (owner_id, name, location, contact, opening_time, closing_time, image_url, description)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      ownerId,
      name.trim(),
      location.trim(),
      contact.trim(),
      openingTime || "06:00:00",
      closingTime || "22:00:00",
      imageUrl || null,
      description || null,
    ]
  );
  return result.insertId;
};

const getAllVenues = async ({ search, sport }) => {
  let query = `
    SELECT 
      v.*,
      vo.full_name AS owner_name,
      vo.business_name,
      COUNT(DISTINCT c.court_id) AS total_courts,
      MIN(c.price_per_hour) AS min_price,
      MAX(c.price_per_hour) AS max_price,
      GROUP_CONCAT(DISTINCT c.sport_type SEPARATOR ', ') AS sports_available
    FROM venues v
    JOIN venue_owners vo ON v.owner_id = vo.owner_id
    LEFT JOIN courts c ON v.venue_id = c.venue_id
    WHERE 1=1
  `;

  const params = [];
  if (search) {
    query += " AND (v.name LIKE ? OR v.location LIKE ? OR v.description LIKE ?)";
    const term = `%${search}%`;
    params.push(term, term, term);
  }

  if (sport && sport.toLowerCase() !== "all") {
    query += " AND v.venue_id IN (SELECT DISTINCT venue_id FROM courts WHERE LOWER(sport_type) = LOWER(?))";
    params.push(sport);
  }

  query += `
    GROUP BY v.venue_id
    ORDER BY v.created_at DESC
  `;

  const [rows] = await db.execute(query, params);
  return rows;
};

const getVenueById = async (venueId) => {
  const [rows] = await db.execute(
    `SELECT v.*, vo.full_name AS owner_name, vo.phone AS owner_phone, vo.business_name
     FROM venues v
     JOIN venue_owners vo ON v.owner_id = vo.owner_id
     WHERE v.venue_id = ?`,
    [venueId]
  );
  if (!rows[0]) return null;

  const venue = rows[0];
  const [courts] = await db.execute(
    "SELECT * FROM courts WHERE venue_id = ? ORDER BY price_per_hour ASC",
    [venueId]
  );
  venue.courts = courts;
  return venue;
};

const getVenuesByOwner = async (ownerId) => {
  const [rows] = await db.execute(
    `SELECT v.*, COUNT(c.court_id) as total_courts
     FROM venues v
     LEFT JOIN courts c ON v.venue_id = c.venue_id
     WHERE v.owner_id = ?
     GROUP BY v.venue_id
     ORDER BY v.created_at DESC`,
    [ownerId]
  );
  return rows;
};

const updateVenue = async (venueId, data) => {
  const fields = [];
  const params = [];

  const allowed = [
    "name",
    "location",
    "contact",
    "opening_time",
    "closing_time",
    "image_url",
    "description",
  ];

  for (const key of allowed) {
    if (data[key] !== undefined) {
      fields.push(`${key} = ?`);
      params.push(data[key]);
    }
  }

  if (fields.length === 0) return null;

  params.push(venueId);
  await db.execute(`UPDATE venues SET ${fields.join(", ")} WHERE venue_id = ?`, params);
  return getVenueById(venueId);
};

const deleteVenue = async (venueId) => {
  const [result] = await db.execute("DELETE FROM venues WHERE venue_id = ?", [venueId]);
  return result.affectedRows > 0;
};

const createCourt = async ({ venueId, name, sportType, pricePerHour }) => {
  const [result] = await db.execute(
    "INSERT INTO courts (venue_id, name, sport_type, price_per_hour) VALUES (?, ?, ?, ?)",
    [venueId, name.trim(), sportType.trim(), pricePerHour]
  );
  return result.insertId;
};

const getCourtsByVenue = async (venueId) => {
  const [rows] = await db.execute(
    "SELECT * FROM courts WHERE venue_id = ? ORDER BY price_per_hour ASC",
    [venueId]
  );
  return rows;
};

const getCourtById = async (courtId) => {
  const [rows] = await db.execute(
    `SELECT c.*, v.name AS venue_name, v.location AS venue_location, v.owner_id
     FROM courts c
     JOIN venues v ON c.venue_id = v.venue_id
     WHERE c.court_id = ?`,
    [courtId]
  );
  return rows[0] || null;
};

module.exports = {
  createVenue,
  getAllVenues,
  getVenueById,
  getVenuesByOwner,
  updateVenue,
  deleteVenue,
  createCourt,
  getCourtsByVenue,
  getCourtById,
};
