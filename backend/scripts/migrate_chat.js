const db = require("../config/db");

async function migrateChat() {
  try {
    console.log("Running migration for match group chat tables...");

    // 1. chat_groups table (one group per activity/match)
    await db.execute(`
      CREATE TABLE IF NOT EXISTS chat_groups (
        group_id INT AUTO_INCREMENT PRIMARY KEY,
        activity_id INT NOT NULL UNIQUE,
        name VARCHAR(150) NOT NULL,
        created_by INT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (activity_id) REFERENCES activities(activity_id) ON DELETE CASCADE,
        FOREIGN KEY (created_by) REFERENCES users(user_id) ON DELETE CASCADE
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    `);
    console.log("✓ chat_groups table ready");

    // 2. chat_group_members table
    await db.execute(`
      CREATE TABLE IF NOT EXISTS chat_group_members (
        member_id INT AUTO_INCREMENT PRIMARY KEY,
        group_id INT NOT NULL,
        user_id INT NOT NULL,
        role ENUM('host', 'member') DEFAULT 'member',
        joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY uq_group_user (group_id, user_id),
        FOREIGN KEY (group_id) REFERENCES chat_groups(group_id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    `);
    console.log("✓ chat_group_members table ready");

    // 3. chat_messages table
    await db.execute(`
      CREATE TABLE IF NOT EXISTS chat_messages (
        message_id INT AUTO_INCREMENT PRIMARY KEY,
        group_id INT NOT NULL,
        sender_id INT NOT NULL,
        message TEXT NOT NULL,
        message_type ENUM('text', 'system') DEFAULT 'text',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (group_id) REFERENCES chat_groups(group_id) ON DELETE CASCADE,
        FOREIGN KEY (sender_id) REFERENCES users(user_id) ON DELETE CASCADE
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    `);
    console.log("✓ chat_messages table ready");

    // 4. Backfill chat groups for any existing accepted activity requests
    const [acceptedRows] = await db.execute(`
      SELECT ar.activity_id, ar.user_id AS player_id, u.full_name AS player_name,
             a.title, a.creator_id
      FROM activity_requests ar
      JOIN activities a ON ar.activity_id = a.activity_id
      JOIN users u ON ar.user_id = u.user_id
      WHERE ar.status = 'accepted'
    `);

    for (const row of acceptedRows) {
      let [groups] = await db.execute(
        "SELECT group_id FROM chat_groups WHERE activity_id = ?",
        [row.activity_id]
      );
      let groupId;
      if (groups.length === 0) {
        const [res] = await db.execute(
          "INSERT INTO chat_groups (activity_id, name, created_by) VALUES (?, ?, ?)",
          [row.activity_id, row.title, row.creator_id]
        );
        groupId = res.insertId;

        await db.execute(
          "INSERT IGNORE INTO chat_group_members (group_id, user_id, role) VALUES (?, ?, 'host')",
          [groupId, row.creator_id]
        );
        await db.execute(
          "INSERT INTO chat_messages (group_id, sender_id, message, message_type) VALUES (?, ?, ?, 'system')",
          [groupId, row.creator_id, `Match group created for '${row.title}'. Discuss timing, venue & gear here!`]
        );
      } else {
        groupId = groups[0].group_id;
      }

      await db.execute(
        "INSERT IGNORE INTO chat_group_members (group_id, user_id, role) VALUES (?, ?, 'member')",
        [groupId, row.player_id]
      );
    }

    console.log(`✓ Backfilled ${acceptedRows.length} existing accepted player(s) into chat groups`);
    console.log("Chat migration completed successfully!");
    process.exit(0);
  } catch (err) {
    console.error("Chat migration error:", err);
    process.exit(1);
  }
}

migrateChat();
