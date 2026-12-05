const db = require("../config/db");

const findOwnerByEmail = async (email) => {
  const [rows] = await db.execute(
    "SELECT * FROM venue_owners WHERE LOWER(email) = LOWER(?)",
    [email.trim()]
  );
  return rows[0] || null;
};

const findOwnerById = async (ownerId) => {
  const [rows] = await db.execute(
    `SELECT owner_id, full_name, email, phone, business_name, status, created_at
     FROM venue_owners WHERE owner_id = ?`,
    [ownerId]
  );
  return rows[0] || null;
};

const createOwner = async ({ fullName, email, passwordHash, phone, businessName }) => {
  const [result] = await db.execute(
    `INSERT INTO venue_owners (full_name, email, password_hash, phone, business_name, status)
     VALUES (?, ?, ?, ?, ?, 'active')`,
    [fullName.trim(), email.trim().toLowerCase(), passwordHash, phone.trim(), businessName ? businessName.trim() : null]
  );
  return result.insertId;
};

const getAllOwners = async () => {
  const [rows] = await db.execute(
    `SELECT owner_id, full_name, email, phone, business_name, status, created_at
     FROM venue_owners ORDER BY created_at DESC`
  );
  return rows;
};

const updateOwnerStatus = async (ownerId, status) => {
  await db.execute("UPDATE venue_owners SET status = ? WHERE owner_id = ?", [status, ownerId]);
  return findOwnerById(ownerId);
};

module.exports = {
  findOwnerByEmail,
  findOwnerById,
  createOwner,
  getAllOwners,
  updateOwnerStatus,
};
