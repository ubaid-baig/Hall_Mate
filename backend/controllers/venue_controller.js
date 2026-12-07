const { Venue, Booking } = require('../models');
const { toPositiveInt, isValidId, escapeRegex } = require('../utils/validators');
const { isValidDate } = require('../utils/date_helper');
const { DATE_TAKEN_STATUSES } = require('../utils/options');
const { venuesToJson, venueToFullJson } = require('../utils/venue_helpers');
const { readPage, pageMeta } = require('../utils/paging');

// GET /api/venues?page=1&limit=10
// Every filter is optional: search, type, area, date, guests, maxRent, features, sort
async function searchVenues(req, res) {
  const { search, type, area, date, guests, maxRent, features, sort } = req.query;
  const { page, limit, skip } = readPage(req.query);

  const filter = { isLive: true };

  if (search && search.trim() !== '') {
    const pattern = { $regex: escapeRegex(search.trim()), $options: 'i' };
    filter.$or = [{ name: pattern }, { area: pattern }];
  }

  if (type) {
    filter.type = type;
  }

  if (area) {
    filter.area = area;
  }

  const guestCount = toPositiveInt(guests);
  if (guestCount) {
    filter.maxGuests = { $gte: guestCount };
  }

  const maxRentValue = toPositiveInt(maxRent);
  if (maxRentValue) {
    filter.rent = { $lte: maxRentValue };
  }

  // features=Parking,Family hall -> the venue must have all of them
  if (features) {
    const wanted = features.split(',').map((item) => item.trim()).filter(Boolean);
    if (wanted.length > 0) {
      filter.features = { $all: wanted };
    }
  }

  // Only venues that are free on this date
  if (date) {
    if (!isValidDate(date)) {
      return res.status(400).json({ message: 'Date must look like 2026-12-19' });
    }
    const takenOnDate = await Booking.find({
      eventDate: date,
      status: { $in: DATE_TAKEN_STATUSES },
    }).select('venue');
    filter._id = { $nin: takenOnDate.map((booking) => booking.venue) };
  }

  let order = { rating: -1, reviewCount: -1, createdAt: 1 };
  if (sort === 'price_low') {
    order = { rent: 1 };
  } else if (sort === 'price_high') {
    order = { rent: -1 };
  } else if (sort === 'newest') {
    order = { createdAt: -1 };
  }

  const total = await Venue.countDocuments(filter);
  const venues = await Venue.find(filter).sort(order).skip(skip).limit(limit);
  const list = await venuesToJson(venues, req.user);

  res.json({ count: list.length, venues: list, meta: pageMeta(page, limit, total) });
}

// GET /api/venues/:id
async function getVenueDetails(req, res) {
  const venue = isValidId(req.params.id) ? await Venue.findById(req.params.id) : null;

  // A venue that is not live can only be seen by its own manager
  const isMine = venue && String(venue.manager) === String(req.user._id);
  if (!venue || (!venue.isLive && !isMine)) {
    return res.status(404).json({ message: 'Venue not found' });
  }

  res.json({ venue: await venueToFullJson(venue, req.user) });
}

module.exports = { searchVenues, getVenueDetails };
