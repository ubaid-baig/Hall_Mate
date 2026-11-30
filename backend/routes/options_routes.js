const express = require('express');
const { getOptions } = require('../controllers/options_controller');

const router = express.Router();

router.get('/', getOptions);

module.exports = router;
