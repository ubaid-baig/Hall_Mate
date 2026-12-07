const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { User, Venue } = require('../models');
const { userToJson } = require('../utils/formatters');
const { isFilled, isPakPhone } = require('../utils/validators');
const { VENUE_TYPES } = require('../utils/options');

function createToken(user) {
  return jwt.sign(
    { id: String(user._id), role: user.role },
    process.env.JWT_SECRET,
    { expiresIn: '7d' }
  );
}

// The user JSON, with the venue id for a manager
async function userAnswer(user) {
  let venueId = null;
  if (user.role === 'manager') {
    const venue = await Venue.findOne({ manager: user._id }).select('_id');
    venueId = venue ? venue._id : null;
  }
  return userToJson(user, venueId);
}

async function signUp(req, res) {
  const { name, email, phone, password, role, venueName, venueType } = req.body;

  if (!isFilled(name) || !isFilled(email) || !isFilled(phone) || !isFilled(password)) {
    return res.status(400).json({ message: 'Please fill in every field' });
  }

  if (!email.includes('@')) {
    return res.status(400).json({ message: 'Please enter a valid email' });
  }

  if (!isPakPhone(phone)) {
    return res.status(400).json({ message: 'Phone must be +92 and then 10 digits, like +92 300 1234567' });
  }

  if (password.length < 8) {
    return res.status(400).json({ message: 'Use at least 8 characters for the password' });
  }

  const userRole = role || 'customer';
  if (userRole !== 'customer' && userRole !== 'manager') {
    return res.status(400).json({ message: 'Role must be customer or manager' });
  }

  if (userRole === 'manager') {
    if (!isFilled(venueName)) {
      return res.status(400).json({ message: 'Please enter the name of your venue' });
    }
    if (!VENUE_TYPES.includes(venueType)) {
      return res.status(400).json({ message: 'Venue type must be Ballroom, Banquet or Outdoor' });
    }
  }

  const cleanEmail = email.toLowerCase().trim();

  const existingUser = await User.findOne({ email: cleanEmail });
  if (existingUser) {
    return res.status(400).json({ message: 'An account with this email already exists' });
  }

  const hashedPassword = await bcrypt.hash(password, 10);

  const user = await User.create({
    name: name.trim(),
    email: cleanEmail,
    phone: phone.trim(),
    password: hashedPassword,
    role: userRole,
  });

  // A manager gets an empty venue of the chosen type (not live yet)
  if (userRole === 'manager') {
    await Venue.create({
      manager: user._id,
      name: venueName.trim(),
      type: venueType,
    });
  }

  res.status(201).json({
    message: 'Your account is ready',
    token: createToken(user),
    user: await userAnswer(user),
  });
}

async function login(req, res) {
  const { email, password } = req.body;

  if (!isFilled(email) || !isFilled(password)) {
    return res.status(400).json({ message: 'Please enter your email and password' });
  }

  const user = await User.findOne({ email: email.toLowerCase().trim() }).select('+password');
  if (!user) {
    return res.status(401).json({ message: 'Wrong email or password' });
  }

  const isMatch = await bcrypt.compare(password, user.password);
  if (!isMatch) {
    return res.status(401).json({ message: 'Wrong email or password' });
  }

  res.json({
    message: 'Login successful',
    token: createToken(user),
    user: await userAnswer(user),
  });
}

async function getMe(req, res) {
  res.json({ user: await userAnswer(req.user) });
}

async function updateMe(req, res) {
  const { name, phone } = req.body;

  if (name !== undefined) {
    if (!isFilled(name)) {
      return res.status(400).json({ message: 'Name cannot be empty' });
    }
    req.user.name = name.trim();
  }

  if (phone !== undefined) {
    if (!isPakPhone(phone)) {
      return res.status(400).json({ message: 'Phone must be +92 and then 10 digits, like +92 300 1234567' });
    }
    req.user.phone = phone.trim();
  }

  await req.user.save();

  res.json({ message: 'Profile updated', user: await userAnswer(req.user) });
}

async function uploadPhoto(req, res) {
  if (!req.file) {
    return res.status(400).json({ message: 'Please choose a photo (field name: photo)' });
  }

  if (req.user.photoUrl) {
    fs.unlink(path.join(__dirname, '..', req.user.photoUrl), () => {});
  }

  req.user.photoUrl = `/uploads/profiles/${req.file.filename}`;
  await req.user.save();

  res.json({ message: 'Profile photo updated', user: await userAnswer(req.user) });
}

async function changePassword(req, res) {
  const { currentPassword, newPassword } = req.body;

  if (!isFilled(currentPassword) || !isFilled(newPassword)) {
    return res.status(400).json({ message: 'Please enter your current and new password' });
  }

  if (newPassword.length < 8) {
    return res.status(400).json({ message: 'Use at least 8 characters for the new password' });
  }

  const user = await User.findById(req.user._id).select('+password');

  const isMatch = await bcrypt.compare(currentPassword, user.password);
  if (!isMatch) {
    return res.status(400).json({ message: 'Your current password is wrong' });
  }

  user.password = await bcrypt.hash(newPassword, 10);
  await user.save();

  res.json({ message: 'Password changed' });
}

// Step 1 of "Forgot password": make a 6-digit code that works for 15 minutes.
// There is no email service yet, so the code is printed in the server
// terminal and also sent back as devCode while testing.
async function forgotPassword(req, res) {
  const { email } = req.body;

  if (!isFilled(email)) {
    return res.status(400).json({ message: 'Please enter your email' });
  }

  const user = await User.findOne({ email: email.toLowerCase().trim() }).select('+resetCode +resetCodeExpiresAt');

  // Sign up already tells when an email is taken, so we can say it here too
  if (!user) {
    return res.status(404).json({ message: 'No Hall Mate account uses this email. Check it, or create an account' });
  }

  const code = String(crypto.randomInt(100000, 1000000));
  user.resetCode = await bcrypt.hash(code, 10);
  user.resetCodeExpiresAt = new Date(Date.now() + 15 * 60 * 1000);
  await user.save();

  console.log(`Password reset code for ${user.email}: ${code}`);

  const answer = { message: 'A 6-digit code has been made for this email' };
  if (process.env.NODE_ENV !== 'production') {
    answer.devCode = code;
  }
  res.json(answer);
}

// Step 2: check the code and save the new password
async function resetPassword(req, res) {
  const { email, code, newPassword } = req.body;

  if (!isFilled(email) || !isFilled(code) || !isFilled(newPassword)) {
    return res.status(400).json({ message: 'Please enter your email, the code and a new password' });
  }

  if (newPassword.length < 8) {
    return res.status(400).json({ message: 'Use at least 8 characters for the new password' });
  }

  const user = await User.findOne({ email: email.toLowerCase().trim() }).select(
    '+password +resetCode +resetCodeExpiresAt'
  );

  const isExpired = !user || !user.resetCode || user.resetCodeExpiresAt < new Date();
  if (isExpired) {
    return res.status(400).json({ message: 'The code is wrong or has expired' });
  }

  const isMatch = await bcrypt.compare(String(code), user.resetCode);
  if (!isMatch) {
    return res.status(400).json({ message: 'The code is wrong or has expired' });
  }

  user.password = await bcrypt.hash(newPassword, 10);
  user.resetCode = null;
  user.resetCodeExpiresAt = null;
  await user.save();

  res.json({ message: 'Password reset. You can now log in with your new password' });
}

module.exports = {
  signUp,
  login,
  getMe,
  updateMe,
  uploadPhoto,
  changePassword,
  forgotPassword,
  resetPassword,
};