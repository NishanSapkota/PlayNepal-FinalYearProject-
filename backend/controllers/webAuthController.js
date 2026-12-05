const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const adminModel = require("../models/adminModel");
const venueOwnerModel = require("../models/venueOwnerModel");

const webLogin = async (req, res) => {
  try {
    const { email, password, role } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        message: "Email and password are required",
      });
    }

    if (role === "admin") {
      const admin = await adminModel.findAdminByEmail(email);
      if (!admin) {
        return res.status(401).json({ message: "Invalid admin credentials" });
      }

      const match = await bcrypt.compare(password, admin.password_hash);
      if (!match) {
        return res.status(401).json({ message: "Invalid admin credentials" });
      }

      const token = jwt.sign(
        {
          adminId: admin.admin_id,
          role: "admin",
          email: admin.email,
          fullName: admin.full_name,
        },
        process.env.JWT_SECRET || "default_jwt_secret_playnepal",
        { expiresIn: "7d" }
      );

      return res.json({
        message: "Admin login successful",
        token,
        user: {
          adminId: admin.admin_id,
          fullName: admin.full_name,
          email: admin.email,
          role: "admin",
        },
      });
    }

    if (role === "venue_owner") {
      const owner = await venueOwnerModel.findOwnerByEmail(email);
      if (!owner) {
        return res.status(401).json({ message: "Invalid venue owner credentials" });
      }

      const match = await bcrypt.compare(password, owner.password_hash);
      if (!match) {
        return res.status(401).json({ message: "Invalid venue owner credentials" });
      }

      if (owner.status === "suspended") {
        return res.status(403).json({ message: "Your venue owner account has been suspended" });
      }

      const token = jwt.sign(
        {
          ownerId: owner.owner_id,
          role: "venue_owner",
          email: owner.email,
          fullName: owner.full_name,
        },
        process.env.JWT_SECRET || "default_jwt_secret_playnepal",
        { expiresIn: "7d" }
      );

      return res.json({
        message: "Venue owner login successful",
        token,
        user: {
          ownerId: owner.owner_id,
          fullName: owner.full_name,
          email: owner.email,
          phone: owner.phone,
          businessName: owner.business_name,
          role: "venue_owner",
        },
      });
    }

    // Auto-detect role if not explicitly provided
    const admin = await adminModel.findAdminByEmail(email);
    if (admin && (await bcrypt.compare(password, admin.password_hash))) {
      const token = jwt.sign(
        {
          adminId: admin.admin_id,
          role: "admin",
          email: admin.email,
          fullName: admin.full_name,
        },
        process.env.JWT_SECRET || "default_jwt_secret_playnepal",
        { expiresIn: "7d" }
      );
      return res.json({
        message: "Admin login successful",
        token,
        user: {
          adminId: admin.admin_id,
          fullName: admin.full_name,
          email: admin.email,
          role: "admin",
        },
      });
    }

    const owner = await venueOwnerModel.findOwnerByEmail(email);
    if (owner && (await bcrypt.compare(password, owner.password_hash))) {
      const token = jwt.sign(
        {
          ownerId: owner.owner_id,
          role: "venue_owner",
          email: owner.email,
          fullName: owner.full_name,
        },
        process.env.JWT_SECRET || "default_jwt_secret_playnepal",
        { expiresIn: "7d" }
      );
      return res.json({
        message: "Venue owner login successful",
        token,
        user: {
          ownerId: owner.owner_id,
          fullName: owner.full_name,
          email: owner.email,
          phone: owner.phone,
          businessName: owner.business_name,
          role: "venue_owner",
        },
      });
    }

    return res.status(401).json({ message: "Invalid email or password" });
  } catch (error) {
    console.error("Web login error:", error);
    res.status(500).json({ message: "Web login failed" });
  }
};

const venueOwnerRegister = async (req, res) => {
  try {
    const { fullName, email, password, phone, businessName } = req.body;

    if (!fullName || !email || !password || !phone) {
      return res.status(400).json({
        message: "Full name, email, password, and phone are required",
      });
    }

    const existing = await venueOwnerModel.findOwnerByEmail(email);
    if (existing) {
      return res.status(409).json({ message: "Email is already registered as a venue owner" });
    }

    const passwordHash = await bcrypt.hash(password, 12);
    const ownerId = await venueOwnerModel.createOwner({
      fullName,
      email,
      passwordHash,
      phone,
      businessName,
    });

    const token = jwt.sign(
      {
        ownerId,
        role: "venue_owner",
        email,
        fullName,
      },
      process.env.JWT_SECRET || "default_jwt_secret_playnepal",
      { expiresIn: "7d" }
    );

    res.status(201).json({
      message: "Venue owner registered successfully",
      token,
      user: {
        ownerId,
        fullName,
        email,
        phone,
        businessName,
        role: "venue_owner",
      },
    });
  } catch (error) {
    console.error("Venue owner registration error:", error);
    res.status(500).json({ message: "Venue owner registration failed" });
  }
};

const getMe = async (req, res) => {
  try {
    if (req.user.role === "admin") {
      const admin = await adminModel.findAdminById(req.user.adminId);
      return res.json({ user: admin });
    } else if (req.user.role === "venue_owner") {
      const owner = await venueOwnerModel.findOwnerById(req.user.ownerId);
      return res.json({ user: owner });
    }
    return res.status(401).json({ message: "Unauthorized" });
  } catch (error) {
    res.status(500).json({ message: "Failed to fetch profile" });
  }
};

module.exports = {
  webLogin,
  venueOwnerRegister,
  getMe,
};
