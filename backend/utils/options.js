// The fixed lists of Hall Mate. They are the same lists the Flutter app uses,
// so a value saved by the app always passes the checks here.

const AREAS = ['Gulshan-e-Iqbal', 'Clifton', 'DHA', 'North Nazimabad', 'PECHS', 'Bahadurabad'];

const VENUE_TYPES = ['Ballroom', 'Banquet', 'Outdoor'];

const FEATURES_BY_TYPE = {
  Banquet: ['Family hall', 'Parking', 'Generator'],
  Ballroom: ['Stage', 'Sound system', 'Valet'],
  Outdoor: ['Marquee', 'Generator', 'Lighting'],
};

const FILTER_AMENITIES = ['Parking', 'Family hall', 'Generator', 'Valet'];

const EVENT_TYPES = ['Walima', 'Barat', 'Mehndi', 'Birthday', 'Corporate'];

const PAYMENT_METHODS = ['Debit / credit card', 'JazzCash', 'Easypaisa', 'Bank transfer'];

const BOOKING_STATUSES = ['Requested', 'Negotiating', 'Accepted', 'Confirmed', 'Completed', 'Declined'];

// Still bargaining
const OPEN_STATUSES = ['Requested', 'Negotiating'];

// A date is taken once a booking for it is accepted, paid or done
const DATE_TAKEN_STATUSES = ['Accepted', 'Confirmed', 'Completed'];

const ABOUT_MAX_LENGTH = 600;
const REVIEW_MAX_LENGTH = 500;
const MESSAGE_MAX_LENGTH = 2000;

module.exports = {
  AREAS,
  VENUE_TYPES,
  FEATURES_BY_TYPE,
  FILTER_AMENITIES,
  EVENT_TYPES,
  PAYMENT_METHODS,
  BOOKING_STATUSES,
  OPEN_STATUSES,
  DATE_TAKEN_STATUSES,
  ABOUT_MAX_LENGTH,
  REVIEW_MAX_LENGTH,
  MESSAGE_MAX_LENGTH,
};
