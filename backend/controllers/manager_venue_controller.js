const { Venue } = require('../models');
const { toPositiveInt, isFilled } = require('../utils/validators');
const {
  AREAS,
  FEATURES_BY_TYPE,
  ADDRESS_MIN_LENGTH,
  ABOUT_MIN_LENGTH,
  ABOUT_MAX_LENGTH,
  KARACHI_BOUNDS,
  LOCATION_ADDRESS_MAX_LENGTH,
} = require('../utils/options');
const { venueToFullJson, updateLiveStatus } = require('../utils/venue_helpers');

async function findMyVenue(user) {
  return Venue.findOne({ manager: user._id });
}

// GET /api/manager/venue
async function getMyVenue(req, res) {
  const venue = await findMyVenue(req.user);
  if (!venue) {
    return res.status(404).json({ message: 'You have no venue yet' });
  }

  res.json({
    venue: await venueToFullJson(venue, req.user),
    features: FEATURES_BY_TYPE[venue.type],
  });
}

// PUT /api/manager/venue
// The "Venue details" form. Same checks, in the same order, as save() in VenueFormController.
async function updateMyVenue(req, res) {
  const venue = await findMyVenue(req.user);
  if (!venue) {
    return res.status(404).json({ message: 'You have no venue yet' });
  }

  const { name, area, address, latitude, longitude, locationAddress, rent, minGuests, maxGuests, about, features } =
    req.body;

  if (!isFilled(name)) {
    return res.status(400).json({ message: 'Please enter the name of your venue' });
  }

  if (!AREAS.includes(area)) {
    return res.status(400).json({ message: `Please pick an area: ${AREAS.join(', ')}` });
  }

  // Required: customers need it to find the venue
  const addressText = typeof address === 'string' ? address.trim() : '';
  if (addressText.length < ADDRESS_MIN_LENGTH) {
    return res.status(400).json({ message: 'Please enter the full address (street, block and a landmark)' });
  }

  const lat = Number(latitude);
  const lng = Number(longitude);
  const hasLocation =
    typeof latitude === 'number' && typeof longitude === 'number' && Number.isFinite(lat) && Number.isFinite(lng);
  if (!hasLocation) {
    return res.status(400).json({ message: 'Please pick your venue location on the map' });
  }
  const insideKarachi =
    lat >= KARACHI_BOUNDS.minLat &&
    lat <= KARACHI_BOUNDS.maxLat &&
    lng >= KARACHI_BOUNDS.minLng &&
    lng <= KARACHI_BOUNDS.maxLng;
  if (!insideKarachi) {
    return res.status(400).json({ message: 'The venue location must be inside Karachi' });
  }
  const locationText = typeof locationAddress === 'string' ? locationAddress.trim() : '';
  if (locationText.length > LOCATION_ADDRESS_MAX_LENGTH) {
    return res.status(400).json({ message: `Please keep the location address under ${LOCATION_ADDRESS_MAX_LENGTH} letters` });
  }

  const rentValue = toPositiveInt(rent);
  if (!rentValue) {
    return res.status(400).json({ message: 'Please enter the rent for one event' });
  }

  const minValue = toPositiveInt(minGuests);
  const maxValue = toPositiveInt(maxGuests);
  if (!minValue || !maxValue || maxValue < minValue) {
    return res.status(400).json({ message: 'Max guests must be more than min guests' });
  }

  // Required: the "About" part of the venue page
  const aboutText = typeof about === 'string' ? about.trim() : '';
  if (aboutText.length < ABOUT_MIN_LENGTH) {
    return res.status(400).json({ message: `Please write at least ${ABOUT_MIN_LENGTH} letters about your venue` });
  }
  if (aboutText.length > ABOUT_MAX_LENGTH) {
    return res.status(400).json({ message: `Please keep About under ${ABOUT_MAX_LENGTH} letters` });
  }

  const allowedFeatures = FEATURES_BY_TYPE[venue.type];
  const featureList = Array.isArray(features) ? features : [];
  const wrongFeature = featureList.find((item) => !allowedFeatures.includes(item));
  if (wrongFeature) {
    return res.status(400).json({
      message: `"${wrongFeature}" is not a ${venue.type} feature. Use: ${allowedFeatures.join(', ')}`,
    });
  }

  venue.name = name.trim();
  venue.area = area;
  venue.address = addressText;
  venue.latitude = lat;
  venue.longitude = lng;
  venue.locationAddress = locationText;
  venue.rent = rentValue;
  venue.minGuests = minValue;
  venue.maxGuests = maxValue;
  venue.about = aboutText;
  venue.features = featureList;

  await updateLiveStatus(venue);

  res.json({
    message: venue.isLive ? 'Customers now see the new details' : 'Saved. Add at least one photo to go live',
    venue: await venueToFullJson(venue, req.user),
  });
}

module.exports = { findMyVenue, getMyVenue, updateMyVenue };