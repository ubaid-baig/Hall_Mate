const express = require('express');
const {
  createBooking,
  getMyBookings,
  getBookingDetails,
  sendOffer,
  acceptOffer,
  declineRequest,
  payAdvance,
  writeReview,
  completeBooking,
} = require('../controllers/booking_controller');
const { protect, onlyCustomer, onlyManager } = require('../middleware/auth_middleware');

const router = express.Router();

router.use(protect);

router.post('/', onlyCustomer, createBooking);
router.get('/', getMyBookings);
router.get('/:id', getBookingDetails);
router.post('/:id/offer', sendOffer);
router.post('/:id/accept', acceptOffer);
router.post('/:id/decline', onlyManager, declineRequest);
router.post('/:id/pay', onlyCustomer, payAdvance);
router.post('/:id/review', onlyCustomer, writeReview);
router.post('/:id/complete', onlyManager, completeBooking);

module.exports = router;
