const mongoose = require('mongoose');

// One chat message. createdAt is the time it was sent.
const messageSchema = new mongoose.Schema(
  {
    chat: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Chat',
      required: true,
    },
    text: {
      type: String,
      required: true,
    },
    // true = the venue sent it, false = the customer sent it
    byManager: {
      type: Boolean,
      required: true,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Message', messageSchema);
