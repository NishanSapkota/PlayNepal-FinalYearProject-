const mysql = require("mysql2/promise");
require("dotenv").config();

function buildPoolConfig() {
  const rawUrl = process.env.DATABASE_URL || process.env.MYSQL_URL;
  const useSsl = process.env.DB_SSL === "true";

  if (rawUrl) {
    const parsed = new URL(rawUrl);
    const sslMode = parsed.searchParams.get("ssl-mode");
    return {
      host: parsed.hostname,
      port: parseInt(parsed.port || "3306", 10),
      user: decodeURIComponent(parsed.username),
      password: decodeURIComponent(parsed.password),
      database: parsed.pathname.replace(/^\//, ""),
      ssl:
        useSsl || (sslMode && sslMode.toUpperCase() !== "DISABLED")
          ? { rejectUnauthorized: false }
          : undefined,
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
    };
  }

  return {
    host: process.env.DB_HOST,
    port: parseInt(process.env.DB_PORT || "3306", 10),
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    ssl: useSsl ? { rejectUnauthorized: false } : undefined,
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
  };
}

const pool = mysql.createPool(buildPoolConfig());

module.exports = pool;
