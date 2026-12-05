const venueModel = require("../models/venueModel");

const listVenues = async (req, res) => {
  try {
    const { search, sport } = req.query;
    const venues = await venueModel.getAllVenues({ search, sport });
    res.json({ venues });
  } catch (error) {
    console.error("List venues error:", error);
    res.status(500).json({ message: "Failed to fetch venues" });
  }
};

const getVenueDetails = async (req, res) => {
  try {
    const venueId = req.params.id;
    const venue = await venueModel.getVenueById(venueId);

    if (!venue) {
      return res.status(404).json({ message: "Venue not found" });
    }

    res.json({ venue });
  } catch (error) {
    console.error("Get venue error:", error);
    res.status(500).json({ message: "Failed to fetch venue details" });
  }
};

const createVenue = async (req, res) => {
  try {
    const { name, location, contact, openingTime, closingTime, description } = req.body;

    if (!name || !location || !contact) {
      return res.status(400).json({
        message: "Name, location, and contact phone are required",
      });
    }

    const ownerId = req.user.role === "admin" ? req.body.ownerId || 1 : req.user.ownerId;

    let imageUrl = req.body.imageUrl || null;
    if (req.file) {
      imageUrl = `/uploads/${req.file.filename}`;
    }

    const venueId = await venueModel.createVenue({
      ownerId,
      name,
      location,
      contact,
      openingTime: openingTime || "06:00:00",
      closingTime: closingTime || "22:00:00",
      imageUrl,
      description,
    });

    const newVenue = await venueModel.getVenueById(venueId);

    res.status(201).json({
      message: "Venue created successfully",
      venue: newVenue,
    });
  } catch (error) {
    console.error("Create venue error:", error);
    res.status(500).json({ message: "Failed to create venue" });
  }
};

const updateVenue = async (req, res) => {
  try {
    const venueId = req.params.id;
    const existing = await venueModel.getVenueById(venueId);

    if (!existing) {
      return res.status(404).json({ message: "Venue not found" });
    }

    if (req.user.role !== "admin" && existing.owner_id !== req.user.ownerId) {
      return res.status(403).json({ message: "Unauthorized to update this venue" });
    }

    const updateData = { ...req.body };
    if (req.file) {
      updateData.image_url = `/uploads/${req.file.filename}`;
    }

    const updated = await venueModel.updateVenue(venueId, updateData);
    res.json({ message: "Venue updated successfully", venue: updated });
  } catch (error) {
    console.error("Update venue error:", error);
    res.status(500).json({ message: "Failed to update venue" });
  }
};

const deleteVenue = async (req, res) => {
  try {
    const venueId = req.params.id;
    const existing = await venueModel.getVenueById(venueId);

    if (!existing) {
      return res.status(404).json({ message: "Venue not found" });
    }

    if (req.user.role !== "admin" && existing.owner_id !== req.user.ownerId) {
      return res.status(403).json({ message: "Unauthorized to delete this venue" });
    }

    await venueModel.deleteVenue(venueId);
    res.json({ message: "Venue deleted successfully" });
  } catch (error) {
    console.error("Delete venue error:", error);
    res.status(500).json({ message: "Failed to delete venue" });
  }
};

const addCourt = async (req, res) => {
  try {
    const venueId = req.params.id;
    const { name, sportType, pricePerHour } = req.body;

    if (!name || !sportType || !pricePerHour) {
      return res.status(400).json({
        message: "Court name, sport type, and hourly price are required",
      });
    }

    const venue = await venueModel.getVenueById(venueId);
    if (!venue) {
      return res.status(404).json({ message: "Venue not found" });
    }

    if (req.user.role !== "admin" && venue.owner_id !== req.user.ownerId) {
      return res.status(403).json({ message: "Unauthorized to add courts to this venue" });
    }

    const courtId = await venueModel.createCourt({
      venueId,
      name,
      sportType,
      pricePerHour: parseFloat(pricePerHour),
    });

    const newCourt = await venueModel.getCourtById(courtId);

    res.status(201).json({
      message: "Court added successfully",
      court: newCourt,
    });
  } catch (error) {
    console.error("Add court error:", error);
    res.status(500).json({ message: "Failed to add court" });
  }
};

const getMyVenues = async (req, res) => {
  try {
    const ownerId = req.user.ownerId;
    const venues = await venueModel.getVenuesByOwner(ownerId);
    res.json({ venues });
  } catch (error) {
    console.error("Get my venues error:", error);
    res.status(500).json({ message: "Failed to fetch your venues" });
  }
};

module.exports = {
  listVenues,
  getVenueDetails,
  createVenue,
  updateVenue,
  deleteVenue,
  addCourt,
  getMyVenues,
};
