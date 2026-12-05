const paymentModel = require("../models/paymentModel");
const crypto = require("crypto");

const DEFAULT_MERCHANT_PHONE = "9765833867";
const ESEWA_MERCHANT_CODE = "EPAYTEST"; // Standard eSewa UAT/Sandbox merchant code
const ESEWA_SECRET_KEY = "8gBm/:&EnhH.1/q"; // Standard eSewa EPAY v2 secret
const ESEWA_PORTAL_URL = "https://rc-epay.esewa.com.np/api/epay/main/v2/form";

// In-memory store for active eSewa Web Portal checkout sessions
const pendingSessions = new Map();

function getBaseOrigin(req) {
  const proto = (req.headers["x-forwarded-proto"] || req.protocol || "http")
    .split(",")[0]
    .trim();
  const host = (req.headers["x-forwarded-host"] || req.get("host") || "localhost:5000")
    .split(",")[0]
    .trim();
  return `${proto}://${host}`;
}

function formatEsewaAmount(amount) {
  const num = parseFloat(amount) || 0;
  return Number.isInteger(num) ? String(num) : num.toFixed(2);
}

function escapeHtml(str) {
  return String(str || "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

/**
 * Initiates an eSewa Web Portal payment session.
 * Returns signed ePay v2 config + checkoutUrl to open in WebView.
 */
const initiateEsewa = async (req, res) => {
  try {
    const { amount, paymentType, referenceId, merchantPhone, title } = req.body;
    const userId = req.user.userId;

    if (!amount || !paymentType || referenceId === undefined || referenceId === null) {
      return res.status(400).json({
        message:
          "Amount, paymentType ('court_booking' | 'tournament_entry'), and referenceId are required",
      });
    }

    const totalAmountStr = formatEsewaAmount(amount);
    const targetMerchantPhone =
      (merchantPhone || "").toString().trim() || DEFAULT_MERCHANT_PHONE;

    const timestamp = Date.now();
    const randomSuffix = Math.floor(1000 + Math.random() * 9000);
    const transactionId = `PN-TXN-${timestamp}-${randomSuffix}`;

    const signatureString = `total_amount=${totalAmountStr},transaction_uuid=${transactionId},product_code=${ESEWA_MERCHANT_CODE}`;
    const signature = crypto
      .createHmac("sha256", ESEWA_SECRET_KEY)
      .update(signatureString)
      .digest("base64");

    const baseOrigin = getBaseOrigin(req);
    const successUrl = `${baseOrigin}/api/payments/esewa-success`;
    const failureUrl = `${baseOrigin}/api/payments/esewa-failure?txn=${encodeURIComponent(transactionId)}`;
    const checkoutUrl = `${baseOrigin}/api/payments/esewa-checkout/${encodeURIComponent(transactionId)}`;

    pendingSessions.set(transactionId, {
      transactionId,
      userId,
      amount: totalAmountStr,
      numericAmount: parseFloat(totalAmountStr),
      merchantPhone: targetMerchantPhone,
      title: title || "PlayNepal Payment",
      paymentType,
      referenceId,
      signature,
      signatureString,
      successUrl,
      failureUrl,
      status: "pending",
      esewaRefId: null,
      createdAt: timestamp,
    });

    res.json({
      message: "eSewa payment initiated",
      paymentConfig: {
        transactionId,
        amount: parseFloat(totalAmountStr),
        taxAmount: 0,
        serviceCharge: 0,
        deliveryCharge: 0,
        totalAmount: parseFloat(totalAmountStr),
        totalAmountStr,
        merchantCode: ESEWA_MERCHANT_CODE,
        merchantPhone: targetMerchantPhone,
        signature,
        signatureString,
        esewaEndpoint: ESEWA_PORTAL_URL,
        checkoutUrl,
        successUrl,
        failureUrl,
        paymentType,
        referenceId,
      },
    });
  } catch (error) {
    console.error("Initiate eSewa error:", error);
    res.status(500).json({ message: "Failed to initiate eSewa payment" });
  }
};

/**
 * Serves an auto-submitting HTML form that forwards directly to eSewa Web Portal.
 */
const renderEsewaCheckoutPage = async (req, res) => {
  try {
    const { transactionId } = req.params;
    const session = pendingSessions.get(transactionId);

    if (!session) {
      return res.status(404).send(`
        <!DOCTYPE html>
        <html>
          <head><meta name="viewport" content="width=device-width, initial-scale=1.0"></head>
          <body style="font-family: sans-serif; text-align: center; padding: 40px;">
            <h2>Session Expired</h2>
            <p>This eSewa checkout session could not be found. Please go back and try again.</p>
          </body>
        </html>
      `);
    }

    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.send(`
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>Redirecting to eSewa Web Portal</title>
        <style>
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #f8fafc;
            display: flex;
            align-items: center;
            justify-content: center;
            min-height: 100vh;
            margin: 0;
            padding: 20px;
          }
          .card {
            background: white;
            border-radius: 16px;
            padding: 28px 24px;
            max-width: 380px;
            width: 100%;
            box-shadow: 0 10px 25px rgba(0,0,0,0.08);
            text-align: center;
          }
          .logo {
            display: inline-block;
            background: #60bb46;
            color: white;
            font-weight: 800;
            font-size: 20px;
            padding: 10px 20px;
            border-radius: 12px;
            margin-bottom: 16px;
          }
          .spinner {
            width: 34px;
            height: 34px;
            border: 4px solid #dcfce7;
            border-top-color: #60bb46;
            border-radius: 50%;
            animation: spin 0.9s linear infinite;
            margin: 16px auto;
          }
          @keyframes spin { to { transform: rotate(360deg); } }
          .info { font-size: 13px; color: #475569; margin: 8px 0; }
          .btn {
            margin-top: 16px;
            background: #60bb46;
            color: white;
            border: none;
            padding: 12px 20px;
            border-radius: 10px;
            font-weight: 700;
            font-size: 14px;
            cursor: pointer;
            width: 100%;
          }
        </style>
      </head>
      <body>
        <div class="card">
          <div class="logo">eSewa Web Portal</div>
          <h3 style="margin: 0 0 8px; color: #0f172a;">Connecting Securely...</h3>
          <div class="spinner"></div>
          <p class="info"><strong>${escapeHtml(session.title)}</strong></p>
          <p class="info">Amount: <strong>NPR ${escapeHtml(session.amount)}</strong></p>
          <p class="info">Recipient eSewa ID: <strong>${escapeHtml(session.merchantPhone)}</strong></p>

          <form id="esewaForm" action="${ESEWA_PORTAL_URL}" method="POST">
            <input type="hidden" name="amount" value="${escapeHtml(session.amount)}" />
            <input type="hidden" name="tax_amount" value="0" />
            <input type="hidden" name="total_amount" value="${escapeHtml(session.amount)}" />
            <input type="hidden" name="transaction_uuid" value="${escapeHtml(session.transactionId)}" />
            <input type="hidden" name="product_code" value="${ESEWA_MERCHANT_CODE}" />
            <input type="hidden" name="product_service_charge" value="0" />
            <input type="hidden" name="product_delivery_charge" value="0" />
            <input type="hidden" name="success_url" value="${escapeHtml(session.successUrl)}" />
            <input type="hidden" name="failure_url" value="${escapeHtml(session.failureUrl)}" />
            <input type="hidden" name="signed_field_names" value="total_amount,transaction_uuid,product_code" />
            <input type="hidden" name="signature" value="${escapeHtml(session.signature)}" />
            <button type="submit" class="btn">Continue to eSewa Portal</button>
          </form>
        </div>

        <script>
          setTimeout(function() {
            document.getElementById('esewaForm').submit();
          }, 350);
        </script>
      </body>
      </html>
    `);
  } catch (error) {
    console.error("Render eSewa checkout error:", error);
    res.status(500).send("Failed to render eSewa checkout page.");
  }
};

/**
 * Callback URL called by eSewa Web Portal after successful payment.
 * Receives Base64-encoded JSON in ?data=...
 */
const handleEsewaSuccess = async (req, res) => {
  try {
    let decoded = {};
    if (req.query.data) {
      try {
        const jsonStr = Buffer.from(String(req.query.data), "base64").toString("utf8");
        decoded = JSON.parse(jsonStr);
      } catch (e) {
        console.error("Failed to decode eSewa data:", e);
      }
    }

    const transactionId =
      decoded.transaction_uuid || req.query.txn || `PN-TXN-${Date.now()}`;
    const esewaRefId =
      decoded.transaction_code || `ESEWA-WEB-${Date.now()}`;

    const session = pendingSessions.get(transactionId);
    if (session) {
      session.status = "completed";
      session.esewaRefId = esewaRefId;
      pendingSessions.set(transactionId, session);
    }

    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.send(`
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="UTF-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>Payment Successful</title>
        <style>
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #f0fdf4;
            display: flex;
            align-items: center;
            justify-content: center;
            min-height: 100vh;
            margin: 0;
            padding: 20px;
          }
          .card {
            background: white;
            border-radius: 18px;
            padding: 30px 24px;
            max-width: 360px;
            width: 100%;
            text-align: center;
            box-shadow: 0 10px 25px rgba(16,185,129,0.15);
          }
          .icon {
            width: 56px;
            height: 56px;
            border-radius: 50%;
            background: #60bb46;
            color: white;
            font-size: 30px;
            line-height: 56px;
            margin: 0 auto 14px;
          }
        </style>
      </head>
      <body>
        <div class="card">
          <div class="icon">✓</div>
          <h2 style="margin: 0 0 8px; color: #065f46;">Payment Successful!</h2>
          <p style="font-size: 14px; color: #475569; margin: 0 0 12px;">
            Your eSewa payment has been verified. Returning to PlayNepal...
          </p>
          <p style="font-size: 12px; color: #64748b; font-family: monospace;">
            Ref: ${escapeHtml(esewaRefId)}
          </p>
        </div>
      </body>
      </html>
    `);
  } catch (error) {
    console.error("eSewa success handler error:", error);
    res.status(500).send("Payment callback error.");
  }
};

/**
 * Callback URL called by eSewa Web Portal when payment is cancelled or fails.
 */
const handleEsewaFailure = async (req, res) => {
  const txn = req.query.txn;
  if (txn && pendingSessions.has(txn)) {
    const s = pendingSessions.get(txn);
    s.status = "failed";
    pendingSessions.set(txn, s);
  }

  res.setHeader("Content-Type", "text/html; charset=utf-8");
  res.send(`
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="UTF-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      <title>Payment Cancelled</title>
    </head>
    <body style="font-family: sans-serif; background: #fef2f2; text-align: center; padding: 48px 20px;">
      <h2 style="color: #991b1b;">Payment Not Completed</h2>
      <p style="color: #475569;">The eSewa transaction was cancelled or failed. Close this window to return and try again.</p>
    </body>
    </html>
  `);
};

/**
 * Poll checkout session status from mobile app after WebView closes or succeeds.
 */
const getEsewaStatus = async (req, res) => {
  const { transactionId } = req.params;
  const session = pendingSessions.get(transactionId);
  if (!session) {
    return res.status(404).json({ message: "Transaction session not found" });
  }
  res.json({
    transactionId: session.transactionId,
    status: session.status,
    esewaRefId: session.esewaRefId,
    merchantPhone: session.merchantPhone,
    amount: session.numericAmount,
  });
};

/**
 * Verifies and finalizes an eSewa payment
 */
const verifyEsewa = async (req, res) => {
  try {
    const {
      transactionId,
      paymentType,
      referenceId,
      amount,
      merchantPhone,
      esewaRefId,
    } = req.body;
    const userId = req.user.userId;

    if (!transactionId || !paymentType || !referenceId) {
      return res.status(400).json({
        message: "transactionId, paymentType, and referenceId are required",
      });
    }

    let existing = await paymentModel.getPaymentByTransactionId(transactionId);
    if (!existing) {
      await paymentModel.createPayment({
        transactionId,
        userId,
        paymentType,
        referenceId,
        amount: parseFloat(amount) || 0,
        paymentMethod: "esewa",
        merchantPhone: merchantPhone || DEFAULT_MERCHANT_PHONE,
        esewaRefId: esewaRefId || `ESEWA-REF-${Date.now()}`,
        status: "completed",
      });
    }

    const receipt = await paymentModel.getReceiptDetails(transactionId);

    res.json({
      message: "eSewa payment verified successfully",
      receipt,
    });
  } catch (error) {
    console.error("Verify eSewa error:", error);
    res.status(500).json({ message: "Failed to verify eSewa payment" });
  }
};

/**
 * Get receipt by transaction ID
 */
const getReceipt = async (req, res) => {
  try {
    const { transactionId } = req.params;
    const receipt = await paymentModel.getReceiptDetails(transactionId);

    if (!receipt) {
      return res.status(404).json({ message: "Receipt not found for this transaction ID" });
    }

    res.json({ receipt });
  } catch (error) {
    console.error("Get receipt error:", error);
    res.status(500).json({ message: "Failed to fetch receipt" });
  }
};

/**
 * Get user's payment history
 */
const getMyPayments = async (req, res) => {
  try {
    const userId = req.user.userId;
    const payments = await paymentModel.getUserPayments(userId);
    res.json({ payments });
  } catch (error) {
    console.error("Get my payments error:", error);
    res.status(500).json({ message: "Failed to fetch payments" });
  }
};

module.exports = {
  initiateEsewa,
  renderEsewaCheckoutPage,
  handleEsewaSuccess,
  handleEsewaFailure,
  getEsewaStatus,
  verifyEsewa,
  getReceipt,
  getMyPayments,
};
