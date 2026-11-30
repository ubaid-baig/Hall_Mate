// One place to import every model from
const User = require('./user_model');
const Venue = require('./venue_model');
const Booking = require('./booking_model');
const Review = require('./review_model');
const Chat = require('./chat_model');
const Message = require('./message_model');
const Notification = require('./notification_model');
const Counter = require('./counter_model');

module.exports = {
  User,
  Venue,
  Booking,
  Review,
  Chat,
  Message,
  Notification,
  Counter,
};
