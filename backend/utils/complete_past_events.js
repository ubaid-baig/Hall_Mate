const { Booking } = require('../models');
const { today } = require('./date_helper');
const notify = require('./notify');

// A confirmed booking whose date has passed becomes Completed,
// and the customer is asked for a review.
// Runs when the server starts and then every hour.
async function completePastEvents() {
  const pastBookings = await Booking.find({
    status: 'Confirmed',
    eventDate: { $lt: today() },
  }).populate('venue', 'name');

  for (const booking of pastBookings) {
    booking.status = 'Completed';
    await booking.save();

    await notify(
      booking.customer,
      'review',
      'How was your event?',
      `Rate ${booking.venue.name} and help other families choose.`,
      { bookingId: booking._id }
    );
  }

  if (pastBookings.length > 0) {
    console.log(`${pastBookings.length} past event(s) marked Completed`);
  }
}

module.exports = completePastEvents;
