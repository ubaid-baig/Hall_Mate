const mongoose = require('mongoose');

// One conversation between a customer and a venue.
// The customer and the venue's manager both see the same chat.
const chatSchema = new mongoose.Schema(
  {
    customer: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    manager: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    venue: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Venue',
      required: true,
    },
    // The booking this chat started from (can be empty)
    booking: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Booking',
      default: null,
    },
    unreadForCustomer: {
      type: Number,
      default: 0,
    },
    unreadForManager: {
      type: Number,
      default: 0,
    },
    lastMessageAt: {
      type: Date,
      default: null,
    },
  },
  { timestamps: true }
);

// One chat per customer per venue
chatSchema.index({ customer: 1, venue: 1 }, { unique: true });

module.exports = mongoose.model('Chat', chatSchema);
