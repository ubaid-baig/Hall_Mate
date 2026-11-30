require('dotenv').config({ quiet: true });
const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');
const connectDatabase = require('./config/database');
const completePastEvents = require('./utils/complete_past_events');
const { notFound, errorHandler } = require('./middleware/error_middleware');

const authRoutes = require('./routes/auth_routes');
const optionsRoutes = require('./routes/options_routes');
const venueRoutes = require('./routes/venue_routes');
const managerRoutes = require('./routes/manager_routes');
const bookingRoutes = require('./routes/booking_routes');
const favouriteRoutes = require('./routes/favourite_routes');
const chatRoutes = require('./routes/chat_routes');
const notificationRoutes = require('./routes/notification_routes');

const app = express();
const PORT = process.env.PORT || 3000;

fs.mkdirSync(path.join(__dirname, 'uploads', 'venues'), { recursive: true });
fs.mkdirSync(path.join(__dirname, 'uploads', 'profiles'), { recursive: true });

app.use(cors());
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

app.get('/', (req, res) => {
  res.json({ message: 'Hall Mate backend is running' });
});

app.use('/api/auth', authRoutes);
app.use('/api/options', optionsRoutes);
app.use('/api/venues', venueRoutes);
app.use('/api/manager', managerRoutes);
app.use('/api/bookings', bookingRoutes);
app.use('/api/favourites', favouriteRoutes);
app.use('/api/chats', chatRoutes);
app.use('/api/notifications', notificationRoutes);

app.use(notFound);
app.use(errorHandler);

async function startServer() {
  try {
    await connectDatabase();
    console.log('MongoDB connected');

    await completePastEvents();
    setInterval(completePastEvents, 60 * 60 * 1000);

    app.listen(PORT, () => {
      console.log(`Server running on http://localhost:${PORT}`);
    });
  } catch (error) {
    console.log('Database connection failed:', error.message);
  }
}

startServer();
