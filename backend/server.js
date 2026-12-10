const express = require("express");
const cors = require("cors");
const path = require("path");
const fs = require("fs");
require("dotenv").config();

const authRoutes = require("./routes/authRoutes");
const userRoutes = require("./routes/userRoutes");
const activityRoutes = require("./routes/activityRoutes");
const tournamentRoutes = require("./routes/tournamentRoutes");
const venueRoutes = require("./routes/venueRoutes");
const bookingRoutes = require("./routes/bookingRoutes");
const adminRoutes = require("./routes/adminRoutes");
const notificationRoutes = require("./routes/notificationRoutes");
const paymentRoutes = require("./routes/paymentRoutes");
const chatRoutes = require("./routes/chatRoutes");

const app = express();

app.set("trust proxy", 1);
app.use(cors());
app.use(express.json());

// Serve static uploaded photos
app.use("/uploads", express.static(path.join(__dirname, "uploads")));

// Direct APK download for mobile testing
app.get("/app.apk", (req, res) => {
  const apkPath = path.join(__dirname, "uploads/playnepal.apk");
  if (fs.existsSync(apkPath)) {
    res.download(apkPath, "PlayNepal.apk");
  } else {
    res.status(404).json({ message: "APK not built yet. Run flutter build apk." });
  }
});

// Serve admin-web built portal
const webDistPath = path.join(__dirname, "../admin-web/dist");
if (fs.existsSync(webDistPath)) {
  app.use("/web", express.static(webDistPath));
}

app.get("/health", (req, res) => {
  res.json({ status: "ok", service: "playnepal-backend" });
});

app.get("/", (req, res) => {
  res.json({
    message: "PlayNepal backend is running",
    webPortal: "/web",
    endpoints: {
      auth: "/api/auth",
      users: "/api/users",
      activities: "/api/activities",
      tournaments: "/api/tournaments",
      venues: "/api/venues",
      bookings: "/api/bookings",
      admin: "/api/admin",
      notifications: "/api/notifications",
      payments: "/api/payments",
      chats: "/api/chats",
    },
  });
});

app.use("/api/auth", authRoutes);
app.use("/api/users", userRoutes);
app.use("/api/activities", activityRoutes);
app.use("/api/tournaments", tournamentRoutes);
app.use("/api/venues", venueRoutes);
app.use("/api/bookings", bookingRoutes);
app.use("/api/admin", adminRoutes);
app.use("/api/notifications", notificationRoutes);
app.use("/api/payments", paymentRoutes);
app.use("/api/chats", chatRoutes);

const PORT = process.env.PORT || 5000;

async function startServer() {
  if (process.env.AUTO_INIT_DB === "true") {
    try {
      const { initDatabase } = require("./scripts/init_db");
      await initDatabase();
    } catch (err) {
      console.error("Database auto-init warning:", err.message);
    }
  }

  app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`Web portal available at http://localhost:${PORT}/web`);
  });
}

startServer();