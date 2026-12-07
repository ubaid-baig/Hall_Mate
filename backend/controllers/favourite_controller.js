const { User, Venue } = require('../models');
const { isValidId } = require('../utils/validators');
const { venuesToJson } = require('../utils/venue_helpers');

// GET /api/favourites?type=Banquet  (newest heart first, type is optional)
async function getFavourites(req, res) {
  const savedIds = req.user.favourites.map((id) => String(id)).reverse();

  const filter = { _id: { $in: req.user.favourites }, isLive: true };
  if (req.query.type && req.query.type !== 'All') {
    filter.type = req.query.type;
  }

  const venues = await Venue.find(filter);
  venues.sort((a, b) => savedIds.indexOf(String(a._id)) - savedIds.indexOf(String(b._id)));

  const list = await venuesToJson(venues, req.user);
  res.json({ count: list.length, venues: list });
}

// POST /api/favourites/:venueId  (tap the heart: saves or removes)
async function toggleFavourite(req, res) {
  const venue = isValidId(req.params.venueId) ? await Venue.findById(req.params.venueId) : null;

  if (!venue || !venue.isLive) {
    return res.status(404).json({ message: 'Venue not found' });
  }

  const isSaved = req.user.favourites.some((id) => String(id) === String(venue._id));

  if (isSaved) {
    await User.updateOne({ _id: req.user._id }, { $pull: { favourites: venue._id } });
    return res.json({ message: 'Removed from saved venues', isFavourite: false });
  }

  await User.updateOne({ _id: req.user._id }, { $addToSet: { favourites: venue._id } });
  res.status(201).json({ message: 'Saved', isFavourite: true });
}

module.exports = { getFavourites, toggleFavourite };
