const express = require("express");
const {
  getStats,
  getUsers,
  updateUserRole,
  getVenueOwners,
  updateOwnerStatus,
} = require("../controllers/adminController");
const authMiddleware = require("../middleware/authMiddleware");
const roleMiddleware = require("../middleware/roleMiddleware");

const router = express.Router();

router.use(authMiddleware, roleMiddleware(["admin"]));

router.get("/stats", getStats);
router.get("/users", getUsers);
router.put("/users/:id/role", updateUserRole);
router.get("/owners", getVenueOwners);
router.put("/owners/:id/status", updateOwnerStatus);

module.exports = router;
