const { Venue, Review, Booking, User } = require('../models');
const { venueToJson } = require('./formatters');
const { today } = require('./date_helper');
const { DATE_TAKEN_STATUSES } = require('./options');

// Puts the cover first, then the other photos, then the videos
// (the Flutter app treats the first photo as the cover)
function sortMedia(list) {
  const cover = list.filter((item) => item.isCover);
  const photos = list.filter((item) => !item.isCover && !item.isVideo);
  const videos = list.filter((item) => item.isVideo);
  return cover.concat(photos, videos);
}

// Groups documents by one of their id fields: { "<venue id>": [...] }
function groupBy(list, field) {
  const groups = {};
  for (const item of list) {
    const key = String(item[field]._id || item[field]);
    if (!groups[key]) {
      groups[key] = [];
    }
    groups[key].push(item);
  }
  return groups;
}

// The future dates of these venues that are already taken
async function getBookedDates(venueIds) {
  const bookings = await Booking.find({
    venue: { $in: venueIds },
    status: { $in: DATE_TAKEN_STATUSES },
    eventDate: { $gte: today() },
  })
    .select('venue eventDate')
    .sort({ eventDate: 1 });
  return groupBy(bookings, 'venue');
}

// Turns a list of venues into full JSON (photos, reviews, booked dates, heart)
// with only 3 extra queries, however many venues there are.
// user = the logged-in user (for the hearts)
async function venuesToJson(venues, user) {
  if (venues.length === 0) {
    return [];
  }

  const venueIds = venues.map((venue) => venue._id);
  const managerIds = venues.map((venue) => venue.manager);

  const managers = await User.find({ _id: { $in: managerIds } }).select('name');
  const reviews = await Review.find({ venue: { $in: venueIds } })
    .populate('customer', 'name')
    .sort({ createdAt: -1 });
  const bookedDates = await getBookedDates(venueIds);

  const reviewsByVenue = groupBy(reviews, 'venue');
  const favouriteIds = (user.favourites || []).map((id) => String(id));

  return venues.map((venue) => {
    const venueId = String(venue._id);
    const manager = managers.find((item) => String(item._id) === String(venue.manager));

    return venueToJson(venue, {
      managerName: manager ? manager.name : '',
      media: sortMedia(venue.media),
      reviews: reviewsByVenue[venueId] || [],
      bookedDates: (bookedDates[venueId] || []).map((booking) => booking.eventDate),
      isFavourite: favouriteIds.includes(venueId),
    });
  });
}

async function venueToFullJson(venue, user) {
  const list = await venuesToJson([venue], user);
  return list[0];
}

// Makes the first photo the cover when the venue has no cover
// (for example after the cover was deleted)
function makeSureThereIsACover(venue) {
  const cover = venue.media.find((item) => item.isCover);
  if (cover) {
    venue.coverUrl = cover.url;
    return;
  }

  const firstPhoto = venue.media.find((item) => !item.isVideo);
  if (firstPhoto) {
    firstPhoto.isCover = true;
    venue.coverUrl = firstPhoto.url;
  } else {
    venue.coverUrl = null;
  }
}

// A venue is shown to customers once it has a rent, an area and at least one photo.
// Called after every save and every photo change (same rule as checkLive in Flutter).
async function updateLiveStatus(venue) {
  const photoCount = venue.media.filter((item) => !item.isVideo).length;
  venue.isLive = venue.rent > 0 && venue.area !== '' && photoCount > 0;
  await venue.save();
}

// Recalculates the stars of a venue from all its reviews
async function updateRating(venueId) {
  const reviews = await Review.find({ venue: venueId }).select('rating');
  let total = 0;
  for (const review of reviews) {
    total = total + review.rating;
  }
  await Venue.updateOne(
    { _id: venueId },
    {
      rating: reviews.length > 0 ? total / reviews.length : 0,
      reviewCount: reviews.length,
    }
  );
}

module.exports = {
  sortMedia,
  venuesToJson,
  venueToFullJson,
  makeSureThereIsACover,
  updateLiveStatus,
  updateRating,
};
