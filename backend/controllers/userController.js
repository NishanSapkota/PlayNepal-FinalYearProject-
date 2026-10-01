const userModel = require("../models/userModel");

/**
 * Controller for retrieving and updating user profile data.
 */

const getUserProfile = async (req, res) => {
  try {
    const targetUserId = parseInt(req.params.id, 10);

    if (isNaN(targetUserId)) {
      return res.status(400).json({ message: "Invalid user ID" });
    }

    const user = await userModel.findUserById(targetUserId);

    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    res.json({
      user: {
        userId: user.user_id,
        fullName: user.full_name,
        email: user.email,
        phone: user.phone,
        role: user.role,
        profileImage: user.profile_image,
        createdAt: user.created_at,
      },
    });
  } catch (error) {
    console.error("Error fetching user profile:", error);
    res.status(500).json({ message: "Failed to retrieve user profile" });
  }
};

const updateUserProfile = async (req, res) => {
  try {
    const targetUserId = parseInt(req.params.id, 10);
    const authenticatedUserId = parseInt(req.user.userId, 10);

    if (isNaN(targetUserId)) {
      return res.status(400).json({ message: "Invalid user ID" });
    }

    // Security check: authenticated user must only update their own profile
    if (targetUserId !== authenticatedUserId) {
      return res.status(403).json({
        message: "Forbidden. You are not authorized to update another user's profile.",
      });
    }

    const { fullName, email, phone } = req.body;

    if (!fullName || !fullName.trim()) {
      return res.status(400).json({ message: "Full name is required" });
    }

    if (!email || !email.trim()) {
      return res.status(400).json({ message: "Email is required" });
    }

    // Email basic validation
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email.trim())) {
      return res.status(400).json({ message: "Invalid email format" });
    }

    // Check if user exists
    const currentUser = await userModel.findUserById(targetUserId);
    if (!currentUser) {
      return res.status(404).json({ message: "User not found" });
    }

    // Check for email or phone collision with other users
    const duplicateCheck = await userModel.findUserByEmailOrPhoneExcludingUser(
      email.trim(),
      phone ? phone.trim() : null,
      targetUserId
    );

    if (duplicateCheck) {
      return res.status(409).json({
        message:
          duplicateCheck.matchedField === "email"
            ? "This email is already in use by another account."
            : "This phone number is already in use by another account.",
      });
    }

    // Perform database update
    const updatedUser = await userModel.updateUser(targetUserId, {
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone ? phone.trim() : null,
    });

    res.json({
      message: "Profile updated successfully",
      user: {
        userId: updatedUser.user_id,
        fullName: updatedUser.full_name,
        email: updatedUser.email,
        phone: updatedUser.phone,
        role: updatedUser.role,
        profileImage: updatedUser.profile_image,
        createdAt: updatedUser.created_at,
      },
    });
  } catch (error) {
    console.error("Error updating user profile:", error);
    res.status(500).json({ message: "Failed to update user profile" });
  }
};

module.exports = {
  getUserProfile,
  updateUserProfile,
};
