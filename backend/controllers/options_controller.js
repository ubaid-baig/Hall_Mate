const {
  AREAS,
  VENUE_TYPES,
  FEATURES_BY_TYPE,
  FILTER_AMENITIES,
  EVENT_TYPES,
  PAYMENT_METHODS,
  BOOKING_STATUSES,
} = require('../utils/options');

// The fixed lists, so the app and the server always use the same values
async function getOptions(req, res) {
  res.json({
    areas: AREAS,
    venueTypes: VENUE_TYPES,
    featuresByType: FEATURES_BY_TYPE,
    filterAmenities: FILTER_AMENITIES,
    eventTypes: EVENT_TYPES,
    paymentMethods: PAYMENT_METHODS,
    bookingStatuses: BOOKING_STATUSES,
  });
}

module.exports = { getOptions };
