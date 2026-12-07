const mongoose = require('mongoose');

// One photo or video of a venue. Saved inside the venue document.
const mediaSchema = new mongoose.Schema(
  {
    title: {
      type: String,
      required: true,
    },
    isVideo: {
      type: Boolean,
      default: false,
    },
    url: {
      type: String,
      required: true,
    },
    isCover: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

const venueSchema = new mongoose.Schema(
  {
    // A manager has one venue
    manager: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true,
    },
    name: {
      type: String,
      required: true,
      trim: true,
    },
    type: {
      type: String,
      required: true,
      enum: { values: ['Ballroom', 'Banquet', 'Outdoor'], message: 'Venue type must be Ballroom, Banquet or Outdoor' },
    },
    area: {
      type: String,
      default: '',
    },
    address: {
      type: String,
      default: '',
    },
    latitude: {
      type: Number,
      default: null,
    },
    longitude: {
      type: Number,
      default: null,
    },
    locationAddress: {
      type: String,
      default: '',
    },
    rent: {
      type: Number,
      default: 0,
    },
    minGuests: {
      type: Number,
      default: 100,
    },
    maxGuests: {
      type: Number,
      default: 300,
    },
    about: {
      type: String,
      default: '',
    },
    features: [String],
    media: [mediaSchema],
    coverUrl: {
      type: String,
      default: null,
    },
    rating: {
      type: Number,
      default: 0,
    },
    reviewCount: {
      type: Number,
      default: 0,
    },
    // false = setup not finished, so customers can't see the venue
    isLive: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Venue', venueSchema);
