const db = require("../config/db");

const createUser = async (fullName, email, passwordHash, phone) => {
  const [result] = await db.execute(
    `INSERT INTO users
     (full_name, email, password_hash, phone)
     VALUES (?, ?, ?, ?)`,
    [fullName, email, passwordHash, phone || null]
  );

  return result.insertId;
};

const findUserByEmail = async (email) => {
  const [rows] = await db.execute(
    "SELECT * FROM users WHERE LOWER(email) = LOWER(?)",
    [email.trim()]
  );

  return rows[0];
};

const findUserByPhone = async (phone) => {
  if (!phone) return null;
  const rawPhone = phone.trim();
  const digitsOnly = rawPhone.replace(/\D/g, "");
  const e164 = rawPhone.startsWith("+") ? rawPhone : `+977${digitsOnly.replace(/^977/, "")}`;
  const localDigits = digitsOnly.startsWith("977") ? digitsOnly.slice(3) : digitsOnly;

  const [rows] = await db.execute(
    "SELECT * FROM users WHERE phone = ? OR phone = ? OR phone = ?",
    [rawPhone, e164, localDigits]
  );

  return rows[0];
};

const findUserByIdentifier = async (identifier) => {
  if (!identifier) return null;
  const trimmed = identifier.trim();

  if (trimmed.includes("@")) {
    return findUserByEmail(trimmed);
  }

  // Check by phone, but if not found check by email as fallback
  const userByPhone = await findUserByPhone(trimmed);
  if (userByPhone) return userByPhone;

  return findUserByEmail(trimmed);
};

const findUserByEmailOrPhone = async (email, phone) => {
  const userByEmail = await findUserByEmail(email);
  if (userByEmail) return { user: userByEmail, matchedField: "email" };

  if (phone) {
    const userByPhone = await findUserByPhone(phone);
    if (userByPhone) return { user: userByPhone, matchedField: "phone" };
  }

  return null;
};

const findUserById = async (userId) => {
  const [rows] = await db.execute(
    `SELECT user_id, full_name, email, phone, role, profile_image, created_at
     FROM users
     WHERE user_id = ?`,
    [userId]
  );

  return rows[0] || null;
};

const findUserByEmailOrPhoneExcludingUser = async (email, phone, excludeUserId) => {
  if (email) {
    const [rows] = await db.execute(
      `SELECT user_id, email, phone
       FROM users
       WHERE LOWER(email) = LOWER(?) AND user_id != ?`,
      [email.trim(), excludeUserId]
    );
    if (rows.length > 0) {
      return { matchedField: "email" };
    }
  }

  if (phone) {
    const rawPhone = phone.trim();
    const digitsOnly = rawPhone.replace(/\D/g, "");
    const e164 = rawPhone.startsWith("+") ? rawPhone : `+977${digitsOnly.replace(/^977/, "")}`;
    const localDigits = digitsOnly.startsWith("977") ? digitsOnly.slice(3) : digitsOnly;

    const [rows] = await db.execute(
      `SELECT user_id, email, phone
       FROM users
       WHERE (phone = ? OR phone = ? OR phone = ?) AND user_id != ?`,
      [rawPhone, e164, localDigits, excludeUserId]
    );
    if (rows.length > 0) {
      return { matchedField: "phone" };
    }
  }

  return null;
};

const updateUser = async (userId, { fullName, email, phone }) => {
  await db.execute(
    `UPDATE users
     SET full_name = ?, email = ?, phone = ?
     WHERE user_id = ?`,
    [fullName.trim(), email.trim().toLowerCase(), phone ? phone.trim() : null, userId]
  );

  return findUserById(userId);
};

module.exports = {
  createUser,
  findUserByEmail,
  findUserByPhone,
  findUserByIdentifier,
  findUserByEmailOrPhone,
  findUserById,
  findUserByEmailOrPhoneExcludingUser,
  updateUser,
};