const mongoose = require('mongoose');

// Keeps a running number, for example the last booking number.
// _id is the counter's name ('booking').
const counterSchema = new mongoose.Schema({
  _id: {
    type: String,
    required: true,
  },
  value: {
    type: Number,
    default: 0,
  },
});

module.exports = mongoose.model('Counter', counterSchema);
