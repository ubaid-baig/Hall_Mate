const mongoose = require('mongoose');

// Connects to MongoDB using MONGO_URI from .env.
// MongoDB creates the hall_mate database by itself when the first data is saved.
async function connectDatabase() {
  await mongoose.connect(process.env.MONGO_URI);
}

module.exports = connectDatabase;
