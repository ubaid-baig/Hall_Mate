const { Counter } = require('../models');

// Gives the next booking number: 1001, 1002, 1003, ...
// $inc adds 1 in one step, so two requests at the same time never get the same number.
async function getNextBookingNumber() {
  const counter = await Counter.findByIdAndUpdate(
    'booking',
    { $inc: { value: 1 } },
    { upsert: true, returnDocument: 'after' }
  );
  return 1000 + counter.value;
}

module.exports = getNextBookingNumber;
