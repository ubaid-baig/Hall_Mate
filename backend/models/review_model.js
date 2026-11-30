const mongoose = require('mongoose');

const reviewSchema = new mongoose.Schema(
  {
    venue: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Venue',
      required: true,
    },
    customer: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    // The booking this review is about. Empty for the demo reviews
    // that were added before the app was used.
    booking: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Booking',
      default: null,
    },
    // For example 'Walima · Nov 2026'
    eventLine: {
      type: String,
      required: true,
    },
    rating: {
      type: Number,
      required: true,
      min: [1, 'Rating must be from 1 to 5'],
      max: [5, 'Rating must be from 1 to 5'],
    },
    text: {
      type: String,
      required: true,
    },
  },
  { timestamps: true }
);

// One review per booking (the empty ones don't count)
reviewSchema.index(
  { booking: 1 },
  { unique: true, partialFilterExpression: { booking: { $type: 'objectId' } } }
);

module.exports = mongoose.model('Review', reviewSchema);
