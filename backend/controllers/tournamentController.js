const tournamentModel = require("../models/tournamentModel");
const paymentModel = require("../models/paymentModel");
const notificationModel = require("../models/notificationModel");
const userModel = require("../models/userModel");

const listTournaments = async (req, res) => {
  try {
    const { sport, status, search } = req.query;
    const userId = req.user ? req.user.userId : null;

    const tournaments = await tournamentModel.getTournaments({
      sport,
      status,
      search,
      userId,
    });

    res.json({ tournaments });
  } catch (error) {
    console.error("List tournaments error:", error);
    res.status(500).json({ message: "Failed to fetch tournaments" });
  }
};

const getTournamentDetails = async (req, res) => {
  try {
    const tournamentId = req.params.id;
    const userId = req.user ? req.user.userId : null;

    const tournament = await tournamentModel.getTournamentById(tournamentId, userId);
    if (!tournament) {
      return res.status(404).json({ message: "Tournament not found" });
    }

    res.json({ tournament });
  } catch (error) {
    console.error("Get tournament error:", error);
    res.status(500).json({ message: "Failed to fetch tournament details" });
  }
};

const createTournament = async (req, res) => {
  try {
    const {
      name,
      sportType,
      location,
      tournamentDate,
      entryFee,
      esewaPhone,
      regDeadline,
      description,
      venueId,
      maxTeams,
    } = req.body;

    if (!name || !sportType || !location || !tournamentDate || !regDeadline) {
      return res.status(400).json({
        message: "Name, sport type, location, tournament date, and registration deadline are required",
      });
    }

    const parsedFee = entryFee ? parseFloat(entryFee) : 0.0;
    const cleanedEsewaPhone = esewaPhone ? esewaPhone.toString().trim() : "";
    if (parsedFee > 0 && !cleanedEsewaPhone) {
      return res.status(400).json({
        message: "eSewa phone number is required when tournament has an entry fee",
      });
    }

    const creatorType = req.user.role === "admin" ? "admin" : "venue_owner";
    const creatorId = req.user.role === "admin" ? req.user.adminId : req.user.ownerId;

    let bannerUrl = req.body.bannerUrl || null;
    if (req.file) {
      bannerUrl = `/uploads/${req.file.filename}`;
    }

    const tournamentId = await tournamentModel.createTournament({
      creatorType,
      creatorId,
      venueId: venueId ? parseInt(venueId) : null,
      name,
      sportType,
      location,
      tournamentDate,
      entryFee: parsedFee,
      esewaPhone: cleanedEsewaPhone || "9765833867",
      regDeadline,
      description,
      bannerUrl,
      maxTeams: maxTeams ? parseInt(maxTeams) : 16,
    });

    const newTournament = await tournamentModel.getTournamentById(tournamentId);

    res.status(201).json({
      message: "Tournament created successfully",
      tournament: newTournament,
    });
  } catch (error) {
    console.error("Create tournament error:", error);
    res.status(500).json({ message: "Failed to create tournament" });
  }
};

const updateTournament = async (req, res) => {
  try {
    const tournamentId = req.params.id;
    const existing = await tournamentModel.getTournamentById(tournamentId);

    if (!existing) {
      return res.status(404).json({ message: "Tournament not found" });
    }

    // Authorization: Must be admin or original creator
    if (req.user.role !== "admin") {
      if (existing.creator_type !== "venue_owner" || existing.creator_id !== req.user.ownerId) {
        return res.status(403).json({ message: "You are not authorized to edit this tournament" });
      }
    }

    const updateData = { ...req.body };
    if (req.file) {
      updateData.banner_url = `/uploads/${req.file.filename}`;
    }

    const updated = await tournamentModel.updateTournament(tournamentId, updateData);
    res.json({ message: "Tournament updated successfully", tournament: updated });
  } catch (error) {
    console.error("Update tournament error:", error);
    res.status(500).json({ message: "Failed to update tournament" });
  }
};

const deleteTournament = async (req, res) => {
  try {
    const tournamentId = req.params.id;
    const existing = await tournamentModel.getTournamentById(tournamentId);

    if (!existing) {
      return res.status(404).json({ message: "Tournament not found" });
    }

    if (req.user.role !== "admin") {
      if (existing.creator_type !== "venue_owner" || existing.creator_id !== req.user.ownerId) {
        return res.status(403).json({ message: "You are not authorized to delete this tournament" });
      }
    }

    await tournamentModel.deleteTournament(tournamentId);
    res.json({ message: "Tournament deleted successfully" });
  } catch (error) {
    console.error("Delete tournament error:", error);
    res.status(500).json({ message: "Failed to delete tournament" });
  }
};

const registerTeam = async (req, res) => {
  try {
    const tournamentId = req.params.id;
    const userId = req.user.userId;
    const { teamName, contactPhone } = req.body;

    if (!teamName || !contactPhone) {
      return res.status(400).json({
        message: "Team name and contact phone number are required",
      });
    }

    const tournament = await tournamentModel.getTournamentById(tournamentId);
    if (!tournament) {
      return res.status(404).json({ message: "Tournament not found" });
    }

    if (tournament.status !== "upcoming") {
      return res.status(400).json({
        message: `Registration is not open for this tournament (${tournament.status})`,
      });
    }

    // Check if registration deadline has passed
    const now = new Date();
    const deadline = new Date(tournament.reg_deadline);
    if (now > deadline) {
      return res.status(400).json({ message: "Registration deadline has passed" });
    }

    // Check max teams
    if (tournament.registered_teams_count >= tournament.max_teams) {
      return res.status(400).json({ message: "Tournament registration is already full" });
    }

    // Generate transaction ID for eSewa payment
    const timestamp = Date.now();
    const randomSuffix = Math.floor(1000 + Math.random() * 9000);
    const transactionId = req.body.transactionId || `PN-TXN-${timestamp}-${randomSuffix}`;
    const paymentMethod = req.body.paymentMethod || "esewa";
    const entryFee = parseFloat(tournament.entry_fee) || 0.0;
    const merchantPhone = req.body.merchantPhone || tournament.esewa_phone || "9765833867";

    const registrationId = await tournamentModel.registerTeam({
      tournamentId,
      userId,
      teamName,
      contactPhone,
      transactionId,
      paymentMethod,
      paymentStatus: entryFee > 0 ? "paid" : "paid",
      amountPaid: entryFee,
    });

    // Record payment if entry fee > 0
    if (entryFee > 0) {
      await paymentModel.createPayment({
        transactionId,
        userId,
        paymentType: "tournament_entry",
        referenceId: registrationId,
        amount: entryFee,
        paymentMethod,
        merchantPhone,
        esewaRefId: req.body.esewaRefId || `ESEWA-${timestamp}`,
        status: "completed",
      });
    }

    // Send notification to tournament creator
    try {
      const user = await userModel.findUserById(userId);
      const registeredByName = user ? user.full_name : "A player";
      await notificationModel.createNotification({
        recipientType: tournament.creator_type,
        recipientId: tournament.creator_id,
        title: "New Tournament Registration",
        message: `${registeredByName} registered team '${teamName}' for '${tournament.name}'. Entry Fee: Rs. ${entryFee} paid via eSewa to ${merchantPhone} (Txn: ${transactionId}). Contact: ${contactPhone}`,
        type: "team_registered",
        referenceId: registrationId,
      });
    } catch (notifErr) {
      console.error("Failed to notify organizer of registration:", notifErr);
    }

    res.status(201).json({
      message: "Team successfully registered and entry fee paid via eSewa!",
      registrationId,
      transactionId,
      merchantPhone,
      entryFee,
    });
  } catch (error) {
    if (error.code === "ER_DUP_ENTRY") {
      return res.status(409).json({ message: "You have already registered for this tournament" });
    }
    console.error("Register team error:", error);
    res.status(500).json({ message: "Failed to register for tournament" });
  }
};

const getTournamentRegistrations = async (req, res) => {
  try {
    const tournamentId = req.params.id;
    const tournament = await tournamentModel.getTournamentById(tournamentId);

    if (!tournament) {
      return res.status(404).json({ message: "Tournament not found" });
    }

    // Check authorization: Admin or creator
    if (req.user.role !== "admin") {
      if (tournament.creator_type !== "venue_owner" || tournament.creator_id !== req.user.ownerId) {
        return res.status(403).json({ message: "Unauthorized to view registrations" });
      }
    }

    const registrations = await tournamentModel.getTournamentRegistrations(tournamentId);
    res.json({ registrations });
  } catch (error) {
    console.error("Get registrations error:", error);
    res.status(500).json({ message: "Failed to fetch registrations" });
  }
};

const updateRegistrationStatus = async (req, res) => {
  try {
    const { regId } = req.params;
    const { status } = req.body;

    if (!["registered", "confirmed", "cancelled"].includes(status)) {
      return res.status(400).json({ message: "Invalid status value" });
    }

    const reg = await tournamentModel.getRegistrationById(regId);
    if (!reg) {
      return res.status(404).json({ message: "Registration not found" });
    }

    const updated = await tournamentModel.updateRegistrationStatus(regId, status);

    // Notify user of confirmation or decline
    try {
      const isConfirmed = status === "confirmed";
      await notificationModel.createNotification({
        recipientType: "user",
        recipientId: reg.user_id,
        title: `Tournament Team ${isConfirmed ? "Confirmed 🎉" : "Declined"}`,
        message: `Your team '${reg.team_name}' for '${reg.tournament_name}' has been ${isConfirmed ? "confirmed" : "declined"} by the organizer.`,
        type: isConfirmed ? "team_accepted" : "team_rejected",
        referenceId: reg.registration_id,
      });
    } catch (notifErr) {
      console.error("Failed to notify user of status update:", notifErr);
    }

    res.json({ message: `Registration marked as ${status}`, registration: updated });
  } catch (error) {
    console.error("Update registration error:", error);
    res.status(500).json({ message: "Failed to update registration status" });
  }
};

const getMyRegistrations = async (req, res) => {
  try {
    const userId = req.user.userId;
    const registrations = await tournamentModel.getUserTournamentRegistrations(userId);
    res.json({ registrations });
  } catch (error) {
    console.error("Get my registrations error:", error);
    res.status(500).json({ message: "Failed to fetch registrations" });
  }
};

const getMyTournaments = async (req, res) => {
  try {
    const creatorType = req.user.role === "admin" ? "admin" : "venue_owner";
    const creatorId = req.user.role === "admin" ? req.user.adminId : req.user.ownerId;

    const tournaments = await tournamentModel.getTournamentsByCreator(creatorType, creatorId);
    res.json({ tournaments });
  } catch (error) {
    console.error("Get my tournaments error:", error);
    res.status(500).json({ message: "Failed to fetch tournaments" });
  }
};

module.exports = {
  listTournaments,
  getTournamentDetails,
  createTournament,
  updateTournament,
  deleteTournament,
  registerTeam,
  getTournamentRegistrations,
  updateRegistrationStatus,
  getMyTournaments,
  getMyRegistrations,
};
