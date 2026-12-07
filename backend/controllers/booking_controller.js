const { Booking, Venue, Review, User } = require('../models');
const { bookingToJson } = require('../utils/formatters');
const { readPage, pageMeta } = require('../utils/paging');
const { toPositiveInt, isValidId } = require('../utils/validators');
const { today, isValidDate, shortDate, monthYear } = require('../utils/date_helper');
const { rupees, advanceOf, balanceOf } = require('../utils/money');
const { updateRating } = require('../utils/venue_helpers');
const getNextBookingNumber = require('../utils/booking_number');
const notify = require('../utils/notify');
const {
  EVENT_TYPES,
  PAYMENT_METHODS,
  BOOKING_STATUSES,
  OPEN_STATUSES,
  DATE_TAKEN_STATUSES,
  REVIEW_MAX_LENGTH,
} = require('../utils/options');

// Fills in the venue and customer details the app shows with a booking
function withDetails(query) {
  return query.populate('venue', 'name coverUrl manager').populate('customer', 'name phone');
}

// Finds a booking that belongs to this user (its customer, or its venue's manager)
async function findMyBooking(bookingId, user) {
  if (!isValidId(bookingId)) {
    return null;
  }

  const booking = await withDetails(Booking.findById(bookingId));
  if (!booking) {
    return null;
  }

  const me = String(user._id);
  const isMyCustomerBooking = user.role === 'customer' && String(booking.customer._id) === me;
  const isMyVenueBooking = user.role === 'manager' && String(booking.venue.manager) === me;

  if (isMyCustomerBooking || isMyVenueBooking) {
    return booking;
  }
  return null;
}

function latestOfferOf(booking) {
  return booking.offers[booking.offers.length - 1];
}

// true when this user must answer the latest offer
function isMyTurn(booking, user) {
  if (!OPEN_STATUSES.includes(booking.status)) {
    return false;
  }
  const iAmManager = user.role === 'manager';
  return latestOfferOf(booking).byManager !== iAmManager;
}

// One booking for the detail screens: the normal booking + the manager's name
async function detailJson(booking, user) {
  const json = bookingToJson(booking, user);
  const manager = booking.venue ? await User.findById(booking.venue.manager).select('name') : null;
  json.managerName = manager ? manager.name : '';
  return json;
}

// Sends the booking back as JSON, read fresh from the database
async function sendBooking(res, bookingId, user, message, statusCode) {
  const booking = await withDetails(Booking.findById(bookingId));
  res.status(statusCode || 200).json({
    message: message,
    booking: await detailJson(booking, user),
  });
}

// POST /api/bookings  (customer sends a request)
async function createBooking(req, res) {
  const { venueId, eventType, eventDate, guests, amount } = req.body;

  const venue = isValidId(venueId) ? await Venue.findById(venueId) : null;
  if (!venue || !venue.isLive) {
    return res.status(404).json({ message: 'Venue not found' });
  }

  if (!EVENT_TYPES.includes(eventType)) {
    return res.status(400).json({ message: `Event type must be one of: ${EVENT_TYPES.join(', ')}` });
  }

  if (!isValidDate(eventDate)) {
    return res.status(400).json({ message: 'Event date must look like 2026-12-19' });
  }

  if (eventDate < today()) {
    return res.status(400).json({ message: 'Please pick today or a later date' });
  }

  const guestCount = toPositiveInt(guests);
  if (!guestCount || guestCount < venue.minGuests || guestCount > venue.maxGuests) {
    return res.status(400).json({ message: `Hall fits ${venue.minGuests} – ${venue.maxGuests} guests` });
  }

  const offerAmount = toPositiveInt(amount);
  if (!offerAmount) {
    return res.status(400).json({ message: 'Please enter your offer' });
  }

  const dateTaken = await Booking.findOne({
    venue: venue._id,
    eventDate: eventDate,
    status: { $in: DATE_TAKEN_STATUSES },
  });
  if (dateTaken) {
    return res.status(400).json({ message: `${venue.name} is already booked on ${shortDate(eventDate)}` });
  }

  const alreadyAsked = await Booking.findOne({
    venue: venue._id,
    eventDate: eventDate,
    customer: req.user._id,
    status: { $in: OPEN_STATUSES },
  });
  if (alreadyAsked) {
    return res.status(400).json({ message: 'You already sent a request for this date' });
  }

  const booking = await Booking.create({
    number: await getNextBookingNumber(),
    customer: req.user._id,
    venue: venue._id,
    eventType: eventType,
    eventDate: eventDate,
    guests: guestCount,
    listedRent: venue.rent,
    status: 'Requested',
    offers: [{ amount: offerAmount, byManager: false, sentAt: new Date() }],
  });

  await notify(
    venue.manager,
    'request',
    'New booking request',
    `${req.user.name} · ${eventType} · ${guestCount} guests · offered ${rupees(offerAmount)}.`,
    { bookingId: booking._id }
  );

  await sendBooking(res, booking._id, req.user, 'Request sent. You will get a notification when the manager replies', 201);
}

// GET /api/bookings?status=Requested&page=1&limit=10
// "counts" = how many bookings each status chip has (for the chip numbers)
async function getMyBookings(req, res) {
  const { page, limit, skip } = readPage(req.query);
  const filter = {};

  if (req.user.role === 'customer') {
    filter.customer = req.user._id;
  } else {
    const venue = await Venue.findOne({ manager: req.user._id }).select('_id');
    if (!venue) {
      return res.json({ count: 0, bookings: [], counts: { All: 0 }, meta: pageMeta(page, limit, 0) });
    }
    filter.venue = venue._id;
  }

  // Chip numbers: count every status before the status filter is added
  const allStatuses = await Booking.find(filter).select('status');
  const counts = { All: allStatuses.length };
  for (const status of BOOKING_STATUSES) {
    counts[status] = allStatuses.filter((booking) => booking.status === status).length;
  }

  if (req.query.status && req.query.status !== 'All') {
    if (!BOOKING_STATUSES.includes(req.query.status)) {
      return res.status(400).json({ message: `Status must be one of: ${BOOKING_STATUSES.join(', ')}` });
    }
    filter.status = req.query.status;
  }

  const total = await Booking.countDocuments(filter);
  const bookings = await withDetails(Booking.find(filter)).sort({ createdAt: -1 }).skip(skip).limit(limit);

  res.json({
    count: bookings.length,
    bookings: bookings.map((booking) => bookingToJson(booking, req.user)),
    counts: counts,
    meta: pageMeta(page, limit, total),
  });
}

// GET /api/bookings/:id
async function getBookingDetails(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }
  res.json({ booking: await detailJson(booking, req.user) });
}

// POST /api/bookings/:id/offer  (either side sends a new price)
async function sendOffer(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (!isMyTurn(booking, req.user)) {
    return res.status(400).json({ message: 'You can send a price only when it is your turn to reply' });
  }

  const amount = toPositiveInt(req.body.amount);
  if (!amount) {
    return res.status(400).json({ message: 'Please enter your price' });
  }

  if (amount === latestOfferOf(booking).amount) {
    return res.status(400).json({ message: 'To agree to this price, tap Accept instead' });
  }

  const byManager = req.user.role === 'manager';

  booking.offers.push({ amount: amount, byManager: byManager, sentAt: new Date() });
  booking.status = 'Negotiating';
  await booking.save();

  const date = shortDate(booking.eventDate);
  if (byManager) {
    await notify(
      booking.customer._id,
      'counter',
      'New counter offer',
      `${booking.venue.name} offered ${rupees(amount)} for ${date}.`,
      { bookingId: booking._id }
    );
  } else {
    await notify(
      booking.venue.manager,
      'counter',
      'New counter offer',
      `${booking.customer.name} offered ${rupees(amount)} for ${date}.`,
      { bookingId: booking._id }
    );
  }

  await sendBooking(res, booking._id, req.user, 'Your offer was sent');
}

// POST /api/bookings/:id/accept  (either side accepts the other side's latest price)
async function acceptOffer(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (!isMyTurn(booking, req.user)) {
    return res.status(400).json({ message: 'You can only accept the other side\'s latest offer' });
  }

  const dateTaken = await Booking.findOne({
    venue: booking.venue._id,
    eventDate: booking.eventDate,
    status: { $in: DATE_TAKEN_STATUSES },
    _id: { $ne: booking._id },
  });
  if (dateTaken) {
    return res.status(409).json({ message: 'This date was just booked by someone else' });
  }

  const price = latestOfferOf(booking).amount;

  booking.status = 'Accepted';
  booking.agreedPrice = price;
  booking.advanceAmount = advanceOf(price);
  booking.balanceAmount = balanceOf(price);
  await booking.save();

  // The date is now taken, so other open requests for the same venue
  // on the same day are declined.
  const others = await Booking.find({
    venue: booking.venue._id,
    eventDate: booking.eventDate,
    status: { $in: OPEN_STATUSES },
    _id: { $ne: booking._id },
  });

  for (const other of others) {
    other.status = 'Declined';
    await other.save();
    await notify(
      other.customer,
      'declined',
      'Date not available',
      `${booking.venue.name} is now booked on ${shortDate(booking.eventDate)}.`,
      { bookingId: other._id }
    );
  }

  const priceText = rupees(price);
  const advanceText = rupees(booking.advanceAmount);

  if (req.user.role === 'manager') {
    await notify(
      booking.customer._id,
      'accepted',
      'Offer accepted',
      `${booking.venue.name} accepted ${priceText}. Pay the ${advanceText} advance to confirm.`,
      { bookingId: booking._id }
    );
  } else {
    await notify(
      booking.venue.manager,
      'accepted',
      'Offer accepted',
      `${booking.customer.name} accepted ${priceText}. The ${advanceText} advance comes next.`,
      { bookingId: booking._id }
    );
  }

  await sendBooking(res, booking._id, req.user, 'Offer accepted');
}

// POST /api/bookings/:id/decline  (manager says no to a request)
async function declineRequest(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (!OPEN_STATUSES.includes(booking.status)) {
    return res.status(400).json({ message: `A ${booking.status} booking cannot be declined` });
  }

  booking.status = 'Declined';
  await booking.save();

  await notify(
    booking.customer._id,
    'declined',
    'Request declined',
    `${booking.venue.name} declined your request for ${shortDate(booking.eventDate)}.`,
    { bookingId: booking._id }
  );

  await sendBooking(res, booking._id, req.user, `${booking.customer.name} has been told`);
}

// POST /api/bookings/:id/pay  (customer pays the 25% advance)
async function payAdvance(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (booking.status !== 'Accepted') {
    return res.status(400).json({ message: 'You can pay only after an offer is accepted' });
  }

  const { paymentMethod } = req.body;
  if (!PAYMENT_METHODS.includes(paymentMethod)) {
    return res.status(400).json({ message: `Payment method must be one of: ${PAYMENT_METHODS.join(', ')}` });
  }

  booking.status = 'Confirmed';
  booking.paymentMethod = paymentMethod;
  booking.paidAt = new Date();
  await booking.save();

  const date = shortDate(booking.eventDate);

  await notify(
    booking.venue.manager,
    'payment',
    'Advance received',
    `${booking.customer.name} paid ${rupees(booking.advanceAmount)} for ${date}.`,
    { bookingId: booking._id }
  );

  await notify(
    booking.customer._id,
    'payment',
    'Booking confirmed',
    `${booking.venue.name} received your ${rupees(booking.advanceAmount)} advance.`,
    { bookingId: booking._id }
  );

  await sendBooking(res, booking._id, req.user, 'Booking confirmed');
}

// POST /api/bookings/:id/review  (customer, after the event)
async function writeReview(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (booking.status !== 'Completed') {
    return res.status(400).json({ message: 'You can review only after the event' });
  }

  if (booking.isReviewed) {
    return res.status(400).json({ message: 'You already reviewed this booking' });
  }

  const rating = toPositiveInt(req.body.rating);
  if (!rating || rating > 5) {
    return res.status(400).json({ message: 'Rating must be from 1 to 5' });
  }

  const text = typeof req.body.text === 'string' ? req.body.text.trim() : '';
  if (text === '') {
    return res.status(400).json({ message: 'Please write a few words' });
  }
  if (text.length > REVIEW_MAX_LENGTH) {
    return res.status(400).json({ message: `Please keep it under ${REVIEW_MAX_LENGTH} letters` });
  }

  await Review.create({
    venue: booking.venue._id,
    customer: req.user._id,
    booking: booking._id,
    eventLine: `${booking.eventType} · ${monthYear(booking.eventDate)}`,
    rating: rating,
    text: text,
  });

  booking.isReviewed = true;
  await booking.save();

  await updateRating(booking.venue._id);

  await notify(
    booking.venue.manager,
    'review',
    'New review',
    `${booking.customer.name} rated your venue ${rating} stars.`,
    { bookingId: booking._id }
  );

  await sendBooking(res, booking._id, req.user, 'Your review has been posted', 201);
}

// POST /api/bookings/:id/complete  (manager, on or after the event day)
// Not needed in normal use: the server completes past events by itself.
async function completeBooking(req, res) {
  const booking = await findMyBooking(req.params.id, req.user);
  if (!booking) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  if (booking.status !== 'Confirmed') {
    return res.status(400).json({ message: 'Only a confirmed booking can be completed' });
  }

  if (booking.eventDate > today()) {
    return res.status(400).json({ message: 'The event has not happened yet' });
  }

  booking.status = 'Completed';
  await booking.save();

  await notify(
    booking.customer._id,
    'review',
    'How was your event?',
    `Rate ${booking.venue.name} and help other families choose.`,
    { bookingId: booking._id }
  );

  await sendBooking(res, booking._id, req.user, 'Event marked as done');
}

module.exports = {
  createBooking,
  getMyBookings,
  getBookingDetails,
  sendOffer,
  acceptOffer,
  declineRequest,
  payAdvance,
  writeReview,
  completeBooking,
};
