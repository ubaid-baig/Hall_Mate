const fs = require('fs');
const path = require('path');
const { isValidId } = require('../utils/validators');
const { venueToFullJson, updateLiveStatus, makeSureThereIsACover } = require('../utils/venue_helpers');
const { findMyVenue } = require('./manager_venue_controller');

function deleteFile(url) {
  fs.unlink(path.join(__dirname, '..', url), () => {});
}

// POST /api/manager/venue/media  (form-data, field name "files", up to 10)
async function uploadMedia(req, res) {
  const venue = await findMyVenue(req.user);

  if (!req.files || req.files.length === 0) {
    return res.status(400).json({ message: 'Please choose at least one photo or video (field name: files)' });
  }

  if (!venue) {
    req.files.forEach((file) => deleteFile(`/uploads/venues/${file.filename}`));
    return res.status(404).json({ message: 'You have no venue yet' });
  }

  let photoNumber = venue.media.filter((item) => !item.isVideo).length;
  let photosAdded = 0;
  let videosAdded = 0;

  for (const file of req.files) {
    const isVideo = file.mimetype.startsWith('video/');
    let title = file.originalname;

    if (!isVideo) {
      photoNumber = photoNumber + 1;
      title = `Photo ${photoNumber}`;
      photosAdded = photosAdded + 1;
    } else {
      videosAdded = videosAdded + 1;
    }

    venue.media.push({
      title: title,
      isVideo: isVideo,
      url: `/uploads/venues/${file.filename}`,
    });
  }

  makeSureThereIsACover(venue);
  await updateLiveStatus(venue);

  res.status(201).json({
    message: `${photosAdded} photo(s) and ${videosAdded} video(s) added`,
    venue: await venueToFullJson(venue, req.user),
  });
}

// PATCH /api/manager/venue/media/:mediaId/cover
async function setCover(req, res) {
  const venue = await findMyVenue(req.user);
  const media = venue && isValidId(req.params.mediaId) ? venue.media.id(req.params.mediaId) : null;

  if (!media) {
    return res.status(404).json({ message: 'Photo not found' });
  }

  if (media.isVideo) {
    return res.status(400).json({ message: 'Only a photo can be the cover' });
  }

  for (const item of venue.media) {
    item.isCover = false;
  }
  media.isCover = true;
  venue.coverUrl = media.url;
  await venue.save();

  res.json({
    message: 'This photo now shows first in search',
    venue: await venueToFullJson(venue, req.user),
  });
}

// DELETE /api/manager/venue/media/:mediaId
async function deleteMedia(req, res) {
  const venue = await findMyVenue(req.user);
  const media = venue && isValidId(req.params.mediaId) ? venue.media.id(req.params.mediaId) : null;

  if (!media) {
    return res.status(404).json({ message: 'File not found' });
  }

  const title = media.title;
  deleteFile(media.url);
  venue.media.pull(media._id);

  makeSureThereIsACover(venue);
  await updateLiveStatus(venue);

  res.json({
    message: `${title} was removed`,
    venue: await venueToFullJson(venue, req.user),
  });
}

module.exports = { uploadMedia, setCover, deleteMedia };
