const express = require("express");
const {
  initiateEsewa,
  renderEsewaCheckoutPage,
  handleEsewaSuccess,
  handleEsewaFailure,
  getEsewaStatus,
  verifyEsewa,
  getReceipt,
  getMyPayments,
} = require("../controllers/paymentController");
const authMiddleware = require("../middleware/authMiddleware");

const router = express.Router();

// Public eSewa Web Portal HTML endpoints (loaded inside WebView / browser redirects)
router.get("/esewa-checkout/:transactionId", renderEsewaCheckoutPage);
router.get("/esewa-success", handleEsewaSuccess);
router.get("/esewa-failure", handleEsewaFailure);

// Protected API endpoints
router.use(authMiddleware);

router.post("/initiate-esewa", initiateEsewa);
router.get("/esewa-status/:transactionId", getEsewaStatus);
router.post("/verify-esewa", verifyEsewa);
router.get("/receipt/:transactionId", getReceipt);
router.get("/my", getMyPayments);

module.exports = router;
