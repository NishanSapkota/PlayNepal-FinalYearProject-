const db = require("../config/db");

async function migrateTournamentEsewa() {
  try {
    console.log("Checking tournaments table for esewa_phone column...");
    const [cols] = await db.execute("DESCRIBE tournaments");
    const colNames = cols.map((c) => c.Field);

    if (!colNames.includes("esewa_phone")) {
      await db.execute(
        "ALTER TABLE tournaments ADD COLUMN esewa_phone VARCHAR(20) DEFAULT '9765833867' AFTER entry_fee"
      );
      console.log("✓ Added esewa_phone column to tournaments");
    } else {
      console.log("✓ esewa_phone column already exists on tournaments");
    }

    process.exit(0);
  } catch (err) {
    console.error("Migration error:", err);
    process.exit(1);
  }
}

migrateTournamentEsewa();
