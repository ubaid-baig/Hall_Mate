const { Notification } = require('../models');
const { notificationToJson } = require('../utils/formatters');
const { isValidId } = require('../utils/validators');

// GET /api/notifications  (newest first)
async function getNotifications(req, res) {
  const notifications = await Notification.find({ user: req.user._id })
    .sort({ createdAt: -1, _id: -1 })
    .limit(100);

  const unreadCount = await Notification.countDocuments({ user: req.user._id, isUnread: true });

  res.json({
    unreadCount: unreadCount,
    notifications: notifications.map(notificationToJson),
  });
}

// PATCH /api/notifications/:id/read
async function markRead(req, res) {
  const notification = isValidId(req.params.id)
    ? await Notification.findOne({ _id: req.params.id, user: req.user._id })
    : null;

  if (!notification) {
    return res.status(404).json({ message: 'Notification not found' });
  }

  notification.isUnread = false;
  await notification.save();

  res.json({ message: 'Marked as read', notification: notificationToJson(notification) });
}

// PATCH /api/notifications/read-all
async function markAllRead(req, res) {
  await Notification.updateMany({ user: req.user._id, isUnread: true }, { isUnread: false });
  res.json({ message: 'All caught up' });
}

module.exports = { getNotifications, markRead, markAllRead };
