const mongoose = require('mongoose');

// One price sent during the bargaining. Saved inside the booking document.
const offerSchema = new mongoose.Schema({
  amount: {
    type: Number,
    required: true,
  },
  // true = the venue sent it, false = the customer sent it
  byManager: {
    type: Boolean,
    required: true,
  },
  sentAt: {
    type: Date,
    default: Date.now,
  },
});

// Status flow:
// Requested -> Negotiating -> Accepted -> Confirmed -> Completed
// (or Declined by the manager)
const bookingSchema = new mongoose.Schema(
  {
    // 1001, 1002, ... shown in the app as HM-1001
    number: {
      type: Number,
      required: true,
      unique: true,
    },
    customer: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    venue: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Venue',
      required: true,
    },
    eventType: {
      type: String,
      required: true,
    },
    // Saved as text like "2026-12-19", so dates compare simply as text
    eventDate: {
      type: String,
      required: true,
    },
    guests: {
      type: Number,
      required: true,
    },
    // The venue's rent when the request was sent
    listedRent: {
      type: Number,
      required: true,
    },
    status: {
      type: String,
      enum: {
        values: ['Requested', 'Negotiating', 'Accepted', 'Confirmed', 'Completed', 'Declined'],
        message: 'Unknown booking status',
      },
      default: 'Requested',
    },
    offers: [offerSchema],
    // Filled when an offer is accepted
    agreedPrice: {
      type: Number,
      default: null,
    },
    advanceAmount: {
      type: Number,
      default: null,
    },
    balanceAmount: {
      type: Number,
      default: null,
    },
    // Filled when the advance is paid
    paymentMethod: {
      type: String,
      default: '',
    },
    paidAt: {
      type: Date,
      default: null,
    },
    isReviewed: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Booking', bookingSchema);
