const express = require("express");
const {
  register,
  login,
} = require("../controllers/authController");
const {
  webLogin,
  venueOwnerRegister,
  getMe,
} = require("../controllers/webAuthController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

// Mobile app auth (users table)
router.post("/register", register);
router.post("/login", login);

// Web portal auth (admins & venue_owners tables)
router.post("/web/login", webLogin);
router.post("/web/venue-owner/register", venueOwnerRegister);
router.get("/web/me", authMiddleware, getMe);

module.exports = router;