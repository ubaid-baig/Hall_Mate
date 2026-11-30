const jwt = require('jsonwebtoken');
const { User } = require('../models');
const { isValidId } = require('../utils/validators');

// Checks the token in "Authorization: Bearer <token>" and puts the user in req.user
async function protect(req, res, next) {
  const header = req.headers.authorization;

  if (!header || !header.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Please log in first' });
  }

  const token = header.split(' ')[1];

  let data;
  try {
    data = jwt.verify(token, process.env.JWT_SECRET);
  } catch (error) {
    return res.status(401).json({ message: 'Your session has expired. Please log in again' });
  }

  const user = isValidId(data.id) ? await User.findById(data.id) : null;
  if (!user) {
    return res.status(401).json({ message: 'Account not found. Please log in again' });
  }

  req.user = user;
  next();
}

function onlyCustomer(req, res, next) {
  if (req.user.role !== 'customer') {
    return res.status(403).json({ message: 'Only customers can do this' });
  }
  next();
}

function onlyManager(req, res, next) {
  if (req.user.role !== 'manager') {
    return res.status(403).json({ message: 'Only venue managers can do this' });
  }
  next();
}

module.exports = { protect, onlyCustomer, onlyManager };
