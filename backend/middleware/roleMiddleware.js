const roleMiddleware = (allowedRoles = []) => {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({
        message: "Authentication required",
      });
    }

    const userRole = req.user.role;
    if (!allowedRoles.includes(userRole)) {
      return res.status(403).json({
        message: `Forbidden. This action requires one of the following roles: ${allowedRoles.join(", ")}`,
      });
    }

    next();
  };
};

module.exports = roleMiddleware;
