const express = require('express');
const { searchVenues, getVenueDetails } = require('../controllers/venue_controller');
const { protect } = require('../middleware/auth_middleware');

const router = express.Router();

router.use(protect);

router.get('/', searchVenues);
router.get('/:id', getVenueDetails);

module.exports = router;
