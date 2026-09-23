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

module.exports = {
  createUser,
  findUserByEmail,
  findUserByPhone,
  findUserByIdentifier,
  findUserByEmailOrPhone,
};