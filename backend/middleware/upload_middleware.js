const path = require('path');
const multer = require('multer');

// Makes an uploader that saves files into uploads/<folder>
function makeUploader(folder, allowVideos, maxSizeMB) {
  const storage = multer.diskStorage({
    destination: function (req, file, callback) {
      callback(null, path.join(__dirname, '..', 'uploads', folder));
    },
    filename: function (req, file, callback) {
      const extension = path.extname(file.originalname).toLowerCase();
      const randomPart = Math.round(Math.random() * 1000000);
      callback(null, `${Date.now()}-${randomPart}${extension}`);
    },
  });

  function fileFilter(req, file, callback) {
    const isImage = file.mimetype.startsWith('image/');
    const isVideo = file.mimetype.startsWith('video/');

    if (isImage || (allowVideos && isVideo)) {
      callback(null, true);
    } else {
      const error = new Error(allowVideos ? 'Only photos and videos can be uploaded' : 'Only photos can be uploaded');
      error.status = 400;
      callback(error);
    }
  }

  return multer({
    storage: storage,
    fileFilter: fileFilter,
    limits: { fileSize: maxSizeMB * 1024 * 1024, files: 10 },
  });
}

const venueUpload = makeUploader('venues', true, 50);
const profileUpload = makeUploader('profiles', false, 5);

module.exports = { venueUpload, profileUpload };
