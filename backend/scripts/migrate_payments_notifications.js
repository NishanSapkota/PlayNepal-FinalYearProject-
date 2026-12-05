const db = require("../config/db");

async function migrate() {
  try {
    console.log("Running migration for payments and notifications...");

    // 1. Create payments table
    await db.execute(`
      CREATE TABLE IF NOT EXISTS payments (
        payment_id INT AUTO_INCREMENT PRIMARY KEY,
        transaction_id VARCHAR(100) NOT NULL UNIQUE,
        user_id INT NOT NULL,
        payment_type ENUM('court_booking', 'tournament_entry') NOT NULL,
        reference_id INT NOT NULL,
        amount DECIMAL(10,2) NOT NULL,
        payment_method VARCHAR(50) DEFAULT 'esewa',
        merchant_phone VARCHAR(20) DEFAULT '9765833867',
        esewa_ref_id VARCHAR(100),
        status ENUM('pending', 'completed', 'failed', 'refunded') DEFAULT 'completed',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    `);
    console.log("✓ payments table ready");

    // 2. Create notifications table
    await db.execute(`
      CREATE TABLE IF NOT EXISTS notifications (
        notification_id INT AUTO_INCREMENT PRIMARY KEY,
        recipient_type ENUM('user', 'venue_owner', 'admin') NOT NULL,
        recipient_id INT NOT NULL,
        title VARCHAR(150) NOT NULL,
        message TEXT NOT NULL,
        type VARCHAR(50) NOT NULL,
        reference_id INT NULL,
        is_read TINYINT(1) DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    `);
    console.log("✓ notifications table ready");

    // 3. Add columns to bookings
    const [bCols] = await db.execute("DESCRIBE bookings");
    const bColNames = bCols.map((c) => c.Field);
    if (!bColNames.includes("payment_status")) {
      await db.execute("ALTER TABLE bookings ADD COLUMN payment_status ENUM('unpaid', 'paid') DEFAULT 'paid'");
      console.log("✓ Added payment_status to bookings");
    }
    if (!bColNames.includes("payment_method")) {
      await db.execute("ALTER TABLE bookings ADD COLUMN payment_method VARCHAR(50) DEFAULT 'esewa'");
      console.log("✓ Added payment_method to bookings");
    }
    if (!bColNames.includes("transaction_id")) {
      await db.execute("ALTER TABLE bookings ADD COLUMN transaction_id VARCHAR(100) NULL");
      console.log("✓ Added transaction_id to bookings");
    }

    // 4. Add columns to tournament_registrations
    const [trCols] = await db.execute("DESCRIBE tournament_registrations");
    const trColNames = trCols.map((c) => c.Field);
    if (!trColNames.includes("payment_status")) {
      await db.execute("ALTER TABLE tournament_registrations ADD COLUMN payment_status ENUM('unpaid', 'paid') DEFAULT 'paid'");
      console.log("✓ Added payment_status to tournament_registrations");
    }
    if (!trColNames.includes("payment_method")) {
      await db.execute("ALTER TABLE tournament_registrations ADD COLUMN payment_method VARCHAR(50) DEFAULT 'esewa'");
      console.log("✓ Added payment_method to tournament_registrations");
    }
    if (!trColNames.includes("transaction_id")) {
      await db.execute("ALTER TABLE tournament_registrations ADD COLUMN transaction_id VARCHAR(100) NULL");
      console.log("✓ Added transaction_id to tournament_registrations");
    }
    if (!trColNames.includes("amount_paid")) {
      await db.execute("ALTER TABLE tournament_registrations ADD COLUMN amount_paid DECIMAL(10,2) DEFAULT 0.00");
      console.log("✓ Added amount_paid to tournament_registrations");
    }

    console.log("All migrations completed successfully!");
    process.exit(0);
  } catch (err) {
    console.error("Migration error:", err);
    process.exit(1);
  }
}

migrate();
