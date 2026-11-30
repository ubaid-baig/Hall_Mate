const express = require('express');
const { getFavourites, toggleFavourite } = require('../controllers/favourite_controller');
const { protect, onlyCustomer } = require('../middleware/auth_middleware');

const router = express.Router();

router.use(protect, onlyCustomer);

router.get('/', getFavourites);
router.post('/:venueId', toggleFavourite);

module.exports = router;
