const express = require('express');
const { getMyVenue, updateMyVenue } = require('../controllers/manager_venue_controller');
const { uploadMedia, setCover, deleteMedia } = require('../controllers/media_controller');
const { getDashboard } = require('../controllers/dashboard_controller');
const { protect, onlyManager } = require('../middleware/auth_middleware');
const { venueUpload } = require('../middleware/upload_middleware');

const router = express.Router();

router.use(protect, onlyManager);

router.get('/dashboard', getDashboard);
router.get('/venue', getMyVenue);
router.put('/venue', updateMyVenue);
router.post('/venue/media', venueUpload.array('files', 10), uploadMedia);
router.patch('/venue/media/:mediaId/cover', setCover);
router.delete('/venue/media/:mediaId', deleteMedia);

module.exports = router;
