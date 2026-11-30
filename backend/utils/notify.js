const { Notification } = require('../models');

// Saves one notification for one user.
// links can have a bookingId and/or a chatId, so the app knows what to open.
async function notify(userId, iconType, title, message, links) {
  await Notification.create({
    user: userId,
    iconType: iconType,
    title: title,
    message: message,
    booking: links && links.bookingId ? links.bookingId : null,
    chat: links && links.chatId ? links.chatId : null,
  });
}

module.exports = notify;
