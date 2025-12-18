module.exports = function ensureRole(role) {
  return function (req, res, next) {
    if (!req.user || !req.user.role) return res.status(401).json({ message: 'Unauthorized' });
    if (req.user.role !== role) return res.status(403).json({ message: 'Forbidden' });
    next();
  };
};
