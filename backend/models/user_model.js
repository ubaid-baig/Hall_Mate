const mongoose = require('mongoose');

const userSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true,
    },
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    phone: {
      type: String,
      required: true,
      trim: true,
    },
    // select: false = never sent back unless we ask for it with .select('+password')
    password: {
      type: String,
      required: true,
      select: false,
    },
    role: {
      type: String,
      enum: { values: ['customer', 'manager'], message: 'Role must be customer or manager' },
      default: 'customer',
    },
    photoUrl: {
      type: String,
      default: null,
    },
    // The venues this customer saved (the hearts)
    favourites: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Venue',
      },
    ],
    resetCode: {
      type: String,
      default: null,
      select: false,
    },
    resetCodeExpiresAt: {
      type: Date,
      default: null,
      select: false,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('User', userSchema);
