// These functions turn MongoDB documents into the JSON the Flutter app reads.
// The field names follow the Flutter models (VenueModel, BookingModel, ...).
const { advanceOf, balanceOf } = require('./money');
const { OPEN_STATUSES } = require('./options');

// The id as text. Works for a filled-in (populated) document or a plain id.
function idOf(value) {
  if (!value) {
    return null;
  }
  if (value._id) {
    return String(value._id);
  }
  return String(value);
}

function userToJson(user, venueId) {
  return {
    id: idOf(user),
    name: user.name,
    email: user.email,
    phone: user.phone,
    role: user.role,
    photoUrl: user.photoUrl,
    venueId: idOf(venueId),
  };
}

function mediaToJson(media) {
  return {
    id: idOf(media),
    title: media.title,
    isVideo: media.isVideo,
    url: media.url,
    isCover: media.isCover,
  };
}

function reviewToJson(review) {
  return {
    id: idOf(review),
    customerName: review.customer && review.customer.name ? review.customer.name : '',
    eventLine: review.eventLine,
    rating: review.rating,
    text: review.text,
    createdAt: review.createdAt,
  };
}

// extra = { managerName, media, reviews, bookedDates, isFavourite }
function venueToJson(venue, extra) {
  const media = extra.media || [];
  const photoCount = media.filter((item) => !item.isVideo).length;

  return {
    id: idOf(venue),
    name: venue.name,
    type: venue.type,
    area: venue.area,
    address: venue.address,
    latitude: venue.latitude,
    longitude: venue.longitude,
    locationAddress: venue.locationAddress || '',
    rent: venue.rent,
    minGuests: venue.minGuests,
    maxGuests: venue.maxGuests,
    about: venue.about,
    features: venue.features,
    managerName: extra.managerName || '',
    isLive: venue.isLive,
    coverUrl: venue.coverUrl,
    rating: Math.round(venue.rating * 10) / 10,
    reviewCount: venue.reviewCount,
    photoCount: photoCount,
    videoCount: media.length - photoCount,
    isFavourite: Boolean(extra.isFavourite),
    bookedDates: extra.bookedDates || [],
    media: media.map(mediaToJson),
    reviews: (extra.reviews || []).map(reviewToJson),
  };
}

// viewer = the logged-in user (decides whose turn it is).
// The booking must have venue (name, coverUrl, manager) and customer (name, phone) filled in.
function bookingToJson(booking, viewer) {
  const offers = booking.offers || [];
  const latest = offers[offers.length - 1];
  const latestAmount = latest ? latest.amount : 0;
  const isOpen = OPEN_STATUSES.includes(booking.status);
  const isManagerTurn = Boolean(isOpen && latest && !latest.byManager);
  const isCustomerTurn = Boolean(isOpen && latest && latest.byManager);
  const isManager = viewer.role === 'manager';
  const isMyTurn = isManager ? isManagerTurn : isCustomerTurn;

  return {
    id: idOf(booking),
    code: `HM-${booking.number}`,
    venueId: idOf(booking.venue),
    venueName: booking.venue && booking.venue.name ? booking.venue.name : '',
    venueCoverUrl: booking.venue && booking.venue.coverUrl ? booking.venue.coverUrl : null,
    customerId: idOf(booking.customer),
    customerName: booking.customer && booking.customer.name ? booking.customer.name : '',
    customerPhone: booking.customer && booking.customer.phone ? booking.customer.phone : '',
    eventType: booking.eventType,
    eventDate: booking.eventDate,
    guests: booking.guests,
    listedRent: booking.listedRent,
    status: booking.status,
    offers: offers.map((offer) => ({
      id: idOf(offer),
      amount: offer.amount,
      byManager: offer.byManager,
      sentAt: offer.sentAt,
    })),
    latestOffer: latestAmount,
    agreedPrice: booking.agreedPrice,
    advance: typeof booking.advanceAmount === 'number' ? booking.advanceAmount : advanceOf(latestAmount),
    balance: typeof booking.balanceAmount === 'number' ? booking.balanceAmount : balanceOf(latestAmount),
    paymentMethod: booking.paymentMethod,
    paidAt: booking.paidAt,
    isReviewed: booking.isReviewed,
    isManagerTurn: isManagerTurn,
    isCustomerTurn: isCustomerTurn,
    canCounter: isMyTurn,
    canAccept: isMyTurn,
    canDecline: isManager && isOpen,
    canPay: !isManager && booking.status === 'Accepted',
    canReview: !isManager && booking.status === 'Completed' && !booking.isReviewed,
    requestedOn: offers.length > 0 ? offers[0].sentAt : booking.createdAt,
    updatedAt: booking.updatedAt,
  };
}

function messageToJson(message) {
  return {
    id: idOf(message),
    text: message.text,
    byManager: message.byManager,
    sentAt: message.createdAt,
  };
}

// The chat must have venue (name, coverUrl), customer (name) and manager (name) filled in.
// messages must already be in order (oldest first).
function chatToJson(chat, messages) {
  const list = messages || [];
  const last = list[list.length - 1];

  return {
    id: idOf(chat),
    venueId: idOf(chat.venue),
    venueName: chat.venue && chat.venue.name ? chat.venue.name : '',
    venueCoverUrl: chat.venue && chat.venue.coverUrl ? chat.venue.coverUrl : null,
    managerName: chat.manager && chat.manager.name ? chat.manager.name : '',
    customerName: chat.customer && chat.customer.name ? chat.customer.name : '',
    bookingId: idOf(chat.booking),
    bookingCode: chat.booking && chat.booking.number ? `HM-${chat.booking.number}` : null,
    bookingDate: chat.booking && chat.booking.eventDate ? chat.booking.eventDate : null,
    bookingStatus: chat.booking && chat.booking.status ? chat.booking.status : null,
    unreadForCustomer: chat.unreadForCustomer,
    unreadForManager: chat.unreadForManager,
    lastText: last ? last.text : 'No messages yet',
    lastTime: last ? last.createdAt : null,
    messages: list.map(messageToJson),
  };
}

function notificationToJson(notification) {
  return {
    id: idOf(notification),
    iconType: notification.iconType,
    title: notification.title,
    message: notification.message,
    isUnread: notification.isUnread,
    bookingId: idOf(notification.booking),
    chatId: idOf(notification.chat),
    createdAt: notification.createdAt,
  };
}

module.exports = {
  idOf,
  userToJson,
  mediaToJson,
  venueToJson,
  bookingToJson,
  messageToJson,
  chatToJson,
  notificationToJson,
};
