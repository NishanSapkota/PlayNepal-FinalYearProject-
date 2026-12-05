const adminModel = require("../models/adminModel");
const venueOwnerModel = require("../models/venueOwnerModel");

const getStats = async (req, res) => {
  try {
    const stats = await adminModel.getSystemStats();
    res.json({ stats });
  } catch (error) {
    console.error("Admin stats error:", error);
    res.status(500).json({ message: "Failed to fetch system stats" });
  }
};

const getUsers = async (req, res) => {
  try {
    const users = await adminModel.getAllUsers();
    res.json({ users });
  } catch (error) {
    console.error("Admin users error:", error);
    res.status(500).json({ message: "Failed to fetch users" });
  }
};

const updateUserRole = async (req, res) => {
  try {
    const userId = req.params.id;
    const { role } = req.body;

    if (!["player", "venue_owner", "admin"].includes(role)) {
      return res.status(400).json({ message: "Invalid role" });
    }

    const updated = await adminModel.updateUserRole(userId, role);
    res.json({ message: `User role updated to ${role}`, user: updated });
  } catch (error) {
    console.error("Admin update role error:", error);
    res.status(500).json({ message: "Failed to update user role" });
  }
};

const getVenueOwners = async (req, res) => {
  try {
    const owners = await venueOwnerModel.getAllOwners();
    res.json({ owners });
  } catch (error) {
    console.error("Admin owners error:", error);
    res.status(500).json({ message: "Failed to fetch venue owners" });
  }
};

const updateOwnerStatus = async (req, res) => {
  try {
    const ownerId = req.params.id;
    const { status } = req.body;

    if (!["active", "pending", "suspended"].includes(status)) {
      return res.status(400).json({ message: "Invalid status" });
    }

    const updated = await venueOwnerModel.updateOwnerStatus(ownerId, status);
    res.json({ message: `Owner status updated to ${status}`, owner: updated });
  } catch (error) {
    console.error("Admin update owner status error:", error);
    res.status(500).json({ message: "Failed to update owner status" });
  }
};

module.exports = {
  getStats,
  getUsers,
  updateUserRole,
  getVenueOwners,
  updateOwnerStatus,
};
