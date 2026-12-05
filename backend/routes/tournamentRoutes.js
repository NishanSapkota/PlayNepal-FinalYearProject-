const express = require("express");
const {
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
} = require("../controllers/tournamentController");
const authMiddleware = require("../middleware/authMiddleware");
const roleMiddleware = require("../middleware/roleMiddleware");
const upload = require("../middleware/uploadMiddleware");

const router = express.Router();

// Public / Player Discovery routes
router.get("/", authMiddleware.optionalAuth, listTournaments);
router.get("/mine", authMiddleware, roleMiddleware(["admin", "venue_owner"]), getMyTournaments);
router.get("/registrations/my", authMiddleware, getMyRegistrations);
router.get("/:id", authMiddleware.optionalAuth, getTournamentDetails);

// Player Registration
router.post("/:id/register", authMiddleware, registerTeam);

// Management routes (Only Venue Owner or Admin)
router.post(
  "/",
  authMiddleware,
  roleMiddleware(["admin", "venue_owner"]),
  upload.single("banner"),
  createTournament
);

router.put(
  "/:id",
  authMiddleware,
  roleMiddleware(["admin", "venue_owner"]),
  upload.single("banner"),
  updateTournament
);

router.delete(
  "/:id",
  authMiddleware,
  roleMiddleware(["admin", "venue_owner"]),
  deleteTournament
);

router.get(
  "/:id/registrations",
  authMiddleware,
  roleMiddleware(["admin", "venue_owner"]),
  getTournamentRegistrations
);

router.put(
  "/:id/registrations/:regId",
  authMiddleware,
  roleMiddleware(["admin", "venue_owner"]),
  updateRegistrationStatus
);

module.exports = router;
