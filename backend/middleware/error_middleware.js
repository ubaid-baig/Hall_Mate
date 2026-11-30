const multer = require('multer');

// Any address that no route matched
function notFound(req, res) {
  res.status(404).json({ message: `Route not found: ${req.method} ${req.originalUrl}` });
}

// Express 5 sends every error from the controllers here,
// so the controllers don't need try/catch.
function errorHandler(error, req, res, next) {
  if (error instanceof multer.MulterError) {
    if (error.code === 'LIMIT_FILE_SIZE') {
      return res.status(400).json({ message: 'This file is too large' });
    }
    if (error.code === 'LIMIT_FILE_COUNT' || error.code === 'LIMIT_UNEXPECTED_FILE') {
      return res.status(400).json({ message: 'Wrong file field name, or more than 10 files' });
    }
    return res.status(400).json({ message: error.message });
  }

  if (error.type === 'entity.parse.failed') {
    return res.status(400).json({ message: 'The request body is not valid JSON' });
  }

  // A rule in a Mongoose schema was broken (required, enum, min, max)
  if (error.name === 'ValidationError') {
    const firstError = Object.values(error.errors)[0];
    return res.status(400).json({ message: firstError.message });
  }

  // An id that is not a real MongoDB id
  if (error.name === 'CastError') {
    return res.status(400).json({ message: 'Invalid id' });
  }

  // A unique field (like email) already has this value
  if (error.code === 11000) {
    return res.status(400).json({ message: 'This already exists' });
  }

  if (error.status) {
    return res.status(error.status).json({ message: error.message });
  }

  console.log(error);
  res.status(500).json({ message: 'Something went wrong on the server' });
}

module.exports = { notFound, errorHandler };
