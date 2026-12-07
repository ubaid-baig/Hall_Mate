// npm run seed
// Deletes ALL data and fills the database with the same demo data as the Flutter app.
require('dotenv').config({ quiet: true });
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const connectDatabase = require('../config/database');
const { User, Venue, Booking, Review, Chat, Message, Notification } = require('../models');
const { advanceOf, balanceOf } = require('../utils/money');
const { updateRating } = require('../utils/venue_helpers');
const getNextBookingNumber = require('../utils/booking_number');
const demo = require('./demo_data');

const PASSWORD = '12345678';
const ASSETS = path.join(__dirname, 'assets');
const UPLOADS = path.join(__dirname, '..', 'uploads');

function emptyFolder(folder) {
  fs.mkdirSync(folder, { recursive: true });
  for (const file of fs.readdirSync(folder)) {
    if (file !== '.gitkeep') {
      fs.rmSync(path.join(folder, file), { force: true });
    }
  }
}

// Copies a demo photo/video into uploads/venues and returns its URL
function copyAsset(assetName, newName) {
  fs.copyFileSync(path.join(ASSETS, assetName), path.join(UPLOADS, 'venues', newName));
  return `/uploads/venues/${newName}`;
}

function at(time) {
  return demo.dateTimeFromToday(time[0], time[1], time[2]);
}

async function seed() {
  await connectDatabase();

  // Wait until Mongoose has finished its own start-up work, then empty the database
  for (const name of mongoose.modelNames()) {
    await mongoose.model(name).init();
  }
  await mongoose.connection.dropDatabase();

  // dropDatabase also removes the indexes (like "email must be unique"), so build them again
  for (const name of mongoose.modelNames()) {
    await mongoose.model(name).syncIndexes();
  }

  emptyFolder(path.join(UPLOADS, 'venues'));
  emptyFolder(path.join(UPLOADS, 'profiles'));
  console.log('Database emptied (old data and uploads removed)');

  const hashed = await bcrypt.hash(PASSWORD, 10);
  const users = {};

  for (const person of demo.customers) {
    users[person.key] = await User.create({
      name: person.name,
      email: person.email,
      phone: person.phone,
      password: hashed,
      role: 'customer',
    });
  }
  for (const person of demo.managers) {
    users[person.key] = await User.create({
      name: person.name,
      email: person.email,
      phone: person.phone,
      password: hashed,
      role: 'manager',
    });
  }

  const venues = {};
  for (const item of demo.venues) {
    const media = [];

    for (let i = 0; i < item.photos.length; i++) {
      const number = String(i + 1).padStart(2, '0');
      const url = copyAsset(`${item.key}-${number}.jpg`, `seed-${item.key}-${number}.jpg`);
      media.push({ title: item.photos[i], url: url, isCover: i === 0 });
    }

    for (const [title, assetName] of item.videos) {
      const url = copyAsset(assetName, `seed-${assetName}`);
      media.push({ title: title, isVideo: true, url: url });
    }

    venues[item.key] = await Venue.create({
      manager: users[item.manager]._id,
      name: item.name,
      type: item.type,
      area: item.area,
      address: item.address,
      latitude: item.latitude,
      longitude: item.longitude,
      locationAddress: item.locationAddress,
      rent: item.rent,
      minGuests: item.minGuests,
      maxGuests: item.maxGuests,
      about: item.about,
      features: item.features,
      media: media,
      coverUrl: media[0].url,
      isLive: true,
    });
  }
  console.log('Users, venues, photos and videos added');

  const bookings = {};
  for (const item of demo.bookings) {
    const venue = venues[item.venue];
    const firstOffer = item.offers[0];
    const lastOffer = item.offers[item.offers.length - 1];
    const lastOfferTime = at([lastOffer[2], lastOffer[3], lastOffer[4]]);
    const isAgreed = ['Accepted', 'Confirmed', 'Completed'].includes(item.status);
    const isPaid = item.status === 'Confirmed' || item.status === 'Completed';

    bookings[item.key] = await Booking.create({
      number: await getNextBookingNumber(),
      customer: users[item.customer]._id,
      venue: venue._id,
      eventType: item.eventType,
      eventDate: demo.daysFromToday(item.days),
      guests: item.guests,
      listedRent: venue.rent,
      status: item.status,
      offers: item.offers.map(([amount, byManager, days, hour, minute]) => ({
        amount: amount,
        byManager: byManager,
        sentAt: at([days, hour, minute]),
      })),
      agreedPrice: isAgreed ? lastOffer[0] : null,
      advanceAmount: isAgreed ? advanceOf(lastOffer[0]) : null,
      balanceAmount: isAgreed ? balanceOf(lastOffer[0]) : null,
      paymentMethod: item.paymentMethod || '',
      paidAt: isPaid ? new Date(lastOfferTime.getTime() + 60 * 60 * 1000) : null,
      createdAt: at([firstOffer[2], firstOffer[3], firstOffer[4]]),
    });
  }

  for (const item of demo.reviews) {
    await Review.create({
      venue: venues[item.venue]._id,
      customer: users[item.customer]._id,
      booking: item.booking ? bookings[item.booking]._id : null,
      eventLine: item.eventLine,
      rating: item.rating,
      text: item.text,
      createdAt: at([item.days, 12, 0]),
    });

    if (item.booking) {
      bookings[item.booking].isReviewed = true;
      await bookings[item.booking].save();
    }
  }

  for (const venue of Object.values(venues)) {
    await updateRating(venue._id);
  }
  console.log('Bookings, offers and reviews added');

  const chats = {};
  for (const item of demo.chats) {
    const venue = venues[item.venue];
    const firstMessage = item.messages[0];
    const lastMessage = item.messages[item.messages.length - 1];

    const chat = await Chat.create({
      customer: users[item.customer]._id,
      manager: venue.manager,
      venue: venue._id,
      booking: bookings[item.booking]._id,
      unreadForCustomer: item.unreadForCustomer || 0,
      unreadForManager: item.unreadForManager || 0,
      lastMessageAt: at([lastMessage[2], lastMessage[3], lastMessage[4]]),
      createdAt: at([firstMessage[2], firstMessage[3], firstMessage[4]]),
    });

    for (const [text, byManager, days, hour, minute] of item.messages) {
      await Message.create({ chat: chat._id, text: text, byManager: byManager, createdAt: at([days, hour, minute]) });
    }

    chats[item.key] = chat;
  }

  for (const item of demo.notifications) {
    await Notification.create({
      user: users[item.user]._id,
      iconType: item.iconType,
      title: item.title,
      message: item.message,
      isUnread: item.isUnread !== false,
      booking: item.booking ? bookings[item.booking]._id : null,
      chat: item.chat ? chats[item.chat]._id : null,
      createdAt: at(item.time),
    });
  }

  for (const item of demo.favourites) {
    await User.updateOne(
      { _id: users[item.customer]._id },
      { $push: { favourites: venues[item.venue]._id } }
    );
  }
  console.log('Chats, notifications and favourites added');

  console.log('');
  console.log('Demo accounts (password for every account: 12345678)');
  console.log('  Customer: ali@hallmate.pk   (Ali Raza)');
  console.log('  Manager:  imran@hallmate.pk (Imran Siddiqui, Shaan Banquet Hall)');

  await mongoose.disconnect();
}

seed().catch(async (error) => {
  console.log('Seeding failed:', error.message);
  await mongoose.disconnect();
  process.exit(1);
});
