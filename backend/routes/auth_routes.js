const express = require('express');
const {
  signUp,
  login,
  getMe,
  updateMe,
  uploadPhoto,
  changePassword,
  forgotPassword,
  resetPassword,
} = require('../controllers/auth_controller');
const { protect } = require('../middleware/auth_middleware');
const { profileUpload } = require('../middleware/upload_middleware');

const router = express.Router();

router.post('/signup', signUp);
router.post('/login', login);
router.post('/forgot-password', forgotPassword);
router.post('/reset-password', resetPassword);

router.get('/me', protect, getMe);
router.put('/me', protect, updateMe);
router.post('/me/photo', protect, profileUpload.single('photo'), uploadPhoto);
router.put('/change-password', protect, changePassword);

module.exports = router;
