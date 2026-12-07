const { Notification } = require('../models');
const { notificationToJson } = require('../utils/formatters');
const { isValidId } = require('../utils/validators');
const { readPage, pageMeta } = require('../utils/paging');

// GET /api/notifications?page=1&limit=10  (newest first)
async function getNotifications(req, res) {
  const { page, limit, skip } = readPage(req.query);

  const total = await Notification.countDocuments({ user: req.user._id });
  const notifications = await Notification.find({ user: req.user._id })
    .sort({ createdAt: -1, _id: -1 })
    .skip(skip)
    .limit(limit);

  const unreadCount = await Notification.countDocuments({ user: req.user._id, isUnread: true });

  res.json({
    unreadCount: unreadCount,
    notifications: notifications.map(notificationToJson),
    meta: pageMeta(page, limit, total),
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
