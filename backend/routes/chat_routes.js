const express = require('express');
const {
  getMyChats,
  openChatForBooking,
  getChat,
  markChatRead,
  sendMessage,
} = require('../controllers/chat_controller');
const { protect } = require('../middleware/auth_middleware');

const router = express.Router();

router.use(protect);

router.get('/', getMyChats);
router.post('/', openChatForBooking);
router.get('/:id', getChat);
router.patch('/:id/read', markChatRead);
router.post('/:id/messages', sendMessage);

module.exports = router;
