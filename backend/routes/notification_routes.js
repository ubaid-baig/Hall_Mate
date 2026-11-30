const express = require('express');
const { getNotifications, markRead, markAllRead } = require('../controllers/notification_controller');
const { protect } = require('../middleware/auth_middleware');

const router = express.Router();

router.use(protect);

router.get('/', getNotifications);
router.patch('/read-all', markAllRead);
router.patch('/:id/read', markRead);

module.exports = router;
