const { Booking, Notification } = require('../models');
const { bookingToJson } = require('../utils/formatters');
const { venueToFullJson } = require('../utils/venue_helpers');
const { findMyVenue } = require('./manager_venue_controller');

// GET /api/manager/dashboard
// The same maths as AppDataController in Flutter
async function getDashboard(req, res) {
  const venue = await findMyVenue(req.user);
  if (!venue) {
    return res.status(404).json({ message: 'You have no venue yet' });
  }

  const bookings = await Booking.find({ venue: venue._id })
    .populate('venue', 'name coverUrl manager')
    .populate('customer', 'name phone')
    .sort({ updatedAt: -1 });

  let newRequests = 0;
  let negotiating = 0;
  let upcoming = 0;
  let advancesReceived = 0;
  let balanceToCollect = 0;

  for (const booking of bookings) {
    if (booking.status === 'Requested') {
      newRequests = newRequests + 1;
    }
    if (booking.status === 'Negotiating') {
      negotiating = negotiating + 1;
    }
    // Advances paid through the app (Confirmed + Completed bookings)
    if (booking.status === 'Confirmed' || booking.status === 'Completed') {
      advancesReceived = advancesReceived + booking.advanceAmount;
    }
    // Balances the customers will pay at the venue (Confirmed bookings)
    if (booking.status === 'Confirmed') {
      upcoming = upcoming + 1;
      balanceToCollect = balanceToCollect + booking.balanceAmount;
    }
  }

  const bookingList = bookings.map((booking) => bookingToJson(booking, req.user));
  const waitingForYou = bookingList.filter((booking) => booking.isManagerTurn);

  const unreadNotifications = await Notification.countDocuments({ user: req.user._id, isUnread: true });

  res.json({
    venue: await venueToFullJson(venue, req.user),
    stats: {
      newRequests: newRequests,
      negotiating: negotiating,
      upcoming: upcoming,
      advancesReceived: advancesReceived,
      balanceToCollect: balanceToCollect,
    },
    waitingForYou: waitingForYou,
    unreadNotifications: unreadNotifications,
  });
}

module.exports = { getDashboard };
