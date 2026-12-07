// Tests every Hall Mate API against the running server.
// 1) npm run seed   2) npm run dev   3) in a second terminal: npm test
// The test changes the data, so run "npm run seed" again afterwards.
const fs = require('fs');
const path = require('path');
const BASE = process.env.TEST_URL || 'http://localhost:3000';
const ASSETS = path.join(__dirname, '..', 'seed', 'assets');
let passed = 0;
let failed = 0;

function check(name, condition, extra) {
  if (condition) {
    passed++;
    console.log('  ok   ' + name);
  } else {
    failed++;
    console.log('  FAIL ' + name + (extra !== undefined ? ' -> ' + JSON.stringify(extra).slice(0, 400) : ''));
  }
}

async function call(method, path, token, body, isForm) {
  const headers = {};
  if (token) headers.Authorization = 'Bearer ' + token;
  let payload;
  if (isForm) {
    payload = body;
  } else if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
    payload = typeof body === 'string' ? body : JSON.stringify(body);
  }
  const res = await fetch(BASE + path, { method, headers, body: payload });
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch (e) { json = text; }
  return { status: res.status, body: json };
}

function pad(n) { return String(n).padStart(2, '0'); }
function day(n) {
  const d = new Date(); d.setDate(d.getDate() + n);
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

(async () => {
  let r;
  console.log('\n# Basics');
  r = await call('GET', '/');
  check('health', r.status === 200);
  r = await call('GET', '/api/nope');
  check('unknown route 404', r.status === 404);
  r = await call('POST', '/api/auth/login', null, '{bad');
  check('bad json 400', r.status === 400 && r.body.message.includes('JSON'));
  r = await call('GET', '/api/options');
  check('options', r.status === 200 && r.body.areas.length === 6 && r.body.featuresByType.Banquet.includes('Family hall'), r.body);

  console.log('\n# Auth');
  r = await call('POST', '/api/auth/login', null, { email: 'ali@hallmate.pk', password: 'wrong123' });
  check('wrong password 401', r.status === 401);
  r = await call('POST', '/api/auth/login', null, { email: 'ALI@hallmate.pk ', password: '12345678' });
  check('ali login', r.status === 200 && r.body.user.role === 'customer' && r.body.user.venueId === null, r.body);
  check('no password in user', r.body.user && r.body.user.password === undefined);
  const ali = r.body.token;
  r = await call('POST', '/api/auth/login', null, { email: 'imran@hallmate.pk', password: '12345678' });
  check('imran login has venueId', r.status === 200 && r.body.user.role === 'manager' && typeof r.body.user.venueId === 'string' && r.body.user.venueId.length === 24, r.body);
  const imran = r.body.token;
  r = await call('GET', '/api/auth/me');
  check('me without token 401', r.status === 401);
  r = await call('GET', '/api/auth/me', 'garbage');
  check('me with bad token 401', r.status === 401);
  r = await call('GET', '/api/auth/me', ali);
  check('me', r.status === 200 && r.body.user.name === 'Ali Raza');

  r = await call('POST', '/api/auth/signup', null, { name: 'X', email: 'test.x@hallmate.test', phone: '1', password: 'short' });
  check('signup short password 400', r.status === 400);
  r = await call('POST', '/api/auth/signup', null, { name: 'X', email: 'nope', phone: '1', password: '12345678' });
  check('signup bad email 400', r.status === 400);
  r = await call('POST', '/api/auth/signup', null, { name: 'X', email: 'test.p@hallmate.test', phone: '03001234567', password: '12345678' });
  check('signup phone without +92 400', r.status === 400 && r.body.message.includes('+92'), r.body);
  r = await call('POST', '/api/auth/signup', null, { name: 'X', email: 'test.p@hallmate.test', phone: '+92 300 12345', password: '12345678' });
  check('signup short phone 400', r.status === 400 && r.body.message.includes('+92'), r.body);
  r = await call('POST', '/api/auth/signup', null, { name: 'X', email: 'ali@hallmate.pk', phone: '1', password: '12345678' });
  check('signup duplicate 400', r.status === 400);
  r = await call('POST', '/api/auth/signup', null, { name: 'Mgr', email: 'test.m@hallmate.test', phone: '1', password: '12345678', role: 'manager' });
  check('manager signup needs venue', r.status === 400);
  r = await call('POST', '/api/auth/signup', null, { name: 'Test Customer', email: 'test.customer@hallmate.test', phone: '+92 300 0000000', password: '12345678' });
  check('customer signup', r.status === 201 && r.body.token && r.body.user.role === 'customer', r.body);
  const tc = r.body.token;
  r = await call('POST', '/api/auth/signup', null, { name: 'New Manager', email: 'test.manager@hallmate.test', phone: '+92 300 1111111', password: '12345678', role: 'manager', venueName: 'Test Lawn', venueType: 'Outdoor' });
  check('manager signup', r.status === 201 && typeof r.body.user.venueId === 'string' && r.body.user.venueId.length === 24, r.body);
  const nm = r.body.token;
  const nmVenueId = r.body.user.venueId;

  r = await call('PUT', '/api/auth/me', tc, { phone: '+92 300 9999999' });
  check('update profile', r.status === 200 && r.body.user.phone === '+92 300 9999999');
  r = await call('PUT', '/api/auth/me', tc, { phone: '12345' });
  check('update profile bad phone 400', r.status === 400);
  r = await call('PUT', '/api/auth/change-password', tc, { currentPassword: 'wrongwrong', newPassword: 'abcdefgh' });
  check('change password wrong current', r.status === 400);
  r = await call('PUT', '/api/auth/change-password', tc, { currentPassword: '12345678', newPassword: 'abcdefgh' });
  check('change password', r.status === 200);
  r = await call('POST', '/api/auth/login', null, { email: 'test.customer@hallmate.test', password: 'abcdefgh' });
  check('login with new password', r.status === 200);

  r = await call('POST', '/api/auth/forgot-password', null, { email: 'nobody@hallmate.test' });
  check('forgot unknown email 404', r.status === 404 && r.body.devCode === undefined, r.body);
  r = await call('POST', '/api/auth/forgot-password', null, { email: 'test.customer@hallmate.test' });
  check('forgot password gives code', r.status === 200 && /^\d{6}$/.test(r.body.devCode), r.body);
  const code = r.body.devCode;
  r = await call('POST', '/api/auth/reset-password', null, { email: 'test.customer@hallmate.test', code: '000000', newPassword: '12345678' });
  check('reset wrong code', r.status === 400);
  r = await call('POST', '/api/auth/reset-password', null, { email: 'test.customer@hallmate.test', code: code, newPassword: '12345678' });
  check('reset password', r.status === 200);
  r = await call('POST', '/api/auth/reset-password', null, { email: 'test.customer@hallmate.test', code: code, newPassword: '12345678' });
  check('code works once', r.status === 400);
  r = await call('POST', '/api/auth/login', null, { email: 'test.customer@hallmate.test', password: '12345678' });
  check('login after reset', r.status === 200);

  const png = fs.readFileSync(path.join(ASSETS, 'v1-01.jpg'));
  let form = new FormData();
  form.append('photo', new Blob([png], { type: 'image/jpeg' }), 'me.jpg');
  r = await call('POST', '/api/auth/me/photo', tc, form, true);
  check('profile photo upload', r.status === 200 && r.body.user.photoUrl.startsWith('/uploads/profiles/'), r.body);
  const photoRes = await fetch(BASE + r.body.user.photoUrl);
  check('profile photo served', photoRes.status === 200);

  console.log('\n# Venues (customer)');
  r = await call('GET', '/api/venues', ali);
  check('search all live (6)', r.status === 200 && r.body.count === 6, r.body.count);
  const shaan = r.body.venues.find((v) => v.name === 'Shaan Banquet Hall');
  const idOfVenue = (name) => r.body.venues.find((v) => v.name === name).id;
  const shaanId = shaan.id;
  const alNoorId = idOfVenue('Al-Noor Banquet & Marquee');
  const noorId = idOfVenue('Noor Ballroom');
  check('venue shape', shaan && shaan.managerName === 'Imran Siddiqui' && shaan.media.length === 16 && shaan.reviews.length === 3 && shaan.photoCount === 15 && shaan.videoCount === 1, shaan && { m: shaan.media.length, p: shaan.photoCount });
  const allSpots = r.body.venues.map((v) => `${v.latitude},${v.longitude}`);
  check('every venue has its own location', r.body.venues.every((v) => typeof v.latitude === 'number' && typeof v.longitude === 'number') && new Set(allSpots).size === allSpots.length, allSpots);
  check('cover first', shaan.media[0].isCover && shaan.media[0].title === 'Main hall' && shaan.media[15].isVideo);
  check('favourites flags', r.body.venues.filter((v) => v.isFavourite).map((v) => v.name).sort().join() === 'Noor Ballroom,Royal Palm Banquet,Shaan Banquet Hall', r.body.venues.map((v) => [v.name, v.isFavourite]));
  check('bookedDates shaan has faisal date', shaan.bookedDates.includes(day(4)), shaan.bookedDates);
  check('review shape', shaan.reviews[0].customerName === 'Sana Khan' && shaan.reviews[0].eventLine.startsWith('Walima ·'), shaan.reviews[0]);
  check('rating 4.3', shaan.rating === 4.3, shaan.rating);
  r = await call('GET', '/api/venues?type=Outdoor', ali);
  check('filter type', r.body.count === 2);
  r = await call('GET', '/api/venues?area=Clifton', ali);
  check('filter area', r.body.count === 1 && r.body.venues[0].name === 'Noor Ballroom');
  r = await call('GET', '/api/venues?guests=700', ali);
  check('filter guests', r.body.count === 2, r.body.venues.map((v) => v.name));
  r = await call('GET', '/api/venues?maxRent=250000', ali);
  check('filter budget', r.body.count === 2, r.body.venues.map((v) => v.name));
  r = await call('GET', '/api/venues?features=Parking,Generator', ali);
  check('filter amenities', r.body.count === 2, r.body.venues.map((v) => v.name));
  r = await call('GET', '/api/venues?date=' + day(4), ali);
  check('filter free on date (Shaan taken)', r.body.count === 5 && !r.body.venues.find((v) => v.id === shaanId));
  r = await call('GET', '/api/venues?search=gulshan', ali);
  check('search text', r.body.count === 4, r.body.venues.map((v) => v.name));
  r = await call('GET', '/api/venues?page=1&limit=4', ali);
  check('page 1 of venues (4, more to come)', r.body.count === 4 && r.body.meta.hasNext === true && r.body.meta.total === 6, r.body.meta);
  r = await call('GET', '/api/venues?page=2&limit=4', ali);
  check('page 2 of venues (2, last page)', r.body.count === 2 && r.body.meta.hasNext === false, r.body.meta);
  r = await call('GET', '/api/venues?date=2026-13-01', ali);
  check('bad date 400', r.status === 400);
  r = await call('GET', '/api/venues/' + shaanId, ali);
  check('venue detail', r.status === 200 && r.body.venue.isFavourite === true);
  r = await call('GET', '/api/venues/' + nmVenueId, ali);
  check('not-live venue hidden', r.status === 404);
  r = await call('GET', '/api/venues/abc', ali);
  check('bad id 404', r.status === 404);
  r = await call('GET', '/api/venues/6b0d4c907ae6591a2edbdf57', ali);
  check('unknown id 404', r.status === 404);
  const mediaRes = await fetch(BASE + shaan.media[0].url);
  check('seed photo served', mediaRes.status === 200 && mediaRes.headers.get('content-type').includes('image'));

  console.log('\n# Favourites');
  r = await call('GET', '/api/favourites', ali);
  check('ali has 3 saved', r.body.count === 3);
  r = await call('POST', '/api/favourites/' + alNoorId, ali);
  check('save', r.status === 201 && r.body.isFavourite === true);
  r = await call('POST', '/api/favourites/' + alNoorId, ali);
  check('unsave', r.status === 200 && r.body.isFavourite === false);
  r = await call('GET', '/api/favourites?type=Ballroom', ali);
  check('saved venues by type', r.status === 200 && r.body.venues.every((v) => v.type === 'Ballroom'), r.body.venues && r.body.venues.map((v) => v.type));
  r = await call('GET', '/api/favourites', imran);
  check('manager cannot use favourites', r.status === 403);

  console.log('\n# Dashboard (seed numbers)');
  r = await call('GET', '/api/manager/dashboard', imran);
  const s = r.body.stats;
  check('dashboard numbers', s && s.newRequests === 2 && s.negotiating === 2 && s.upcoming === 1 && s.advancesReceived === 147500 && s.balanceToCollect === 217500, s);
  check('waiting for you = zainab + 2 requests', r.body.waitingForYou.length === 3, r.body.waitingForYou.map((b) => b.customerName));
  check('unread notifications 4', r.body.unreadNotifications === 4, r.body.unreadNotifications);
  r = await call('GET', '/api/manager/dashboard', ali);
  check('customer blocked from dashboard', r.status === 403);

  console.log('\n# Bookings list');
  r = await call('GET', '/api/bookings', ali);
  check('ali has 4 bookings', r.body.count === 4, r.body.count);
  const b1042 = r.body.bookings.find((b) => b.venueName === 'Shaan Banquet Hall');
  const royalBookingId = r.body.bookings.find((b) => b.venueName === 'Royal Palm Banquet').id;
  check('booking shape', b1042.offers.length === 2 && b1042.offers[1].byManager === true && b1042.isCustomerTurn && b1042.canAccept && b1042.latestOffer === 280000 && b1042.advance === 70000 && b1042.code.startsWith('HM-'), b1042);
  check('booking chip counts', r.body.counts.All === 4 && r.body.counts.Completed === 1 && r.body.meta.hasNext === false, r.body.counts);
  r = await call('GET', '/api/bookings?status=Completed', ali);
  check('filter status', r.body.count === 1 && r.body.bookings[0].canReview === true && r.body.bookings[0].isReviewed === false);
  check('counts stay for every chip', r.body.counts.All === 4, r.body.counts);
  r = await call('GET', '/api/bookings?page=1&limit=1', imran);
  check('bookings page of 1', r.body.count === 1 && r.body.meta.total === 7 && r.body.meta.hasNext === true, r.body.meta);
  r = await call('GET', '/api/bookings?status=Nope', ali);
  check('bad status 400', r.status === 400);
  r = await call('GET', '/api/bookings', imran);
  check('imran has 7 bookings', r.body.count === 7, r.body.count);
  r = await call('GET', '/api/bookings/' + b1042.id, tc);
  check('other customer cannot see', r.status === 404);
  r = await call('GET', '/api/bookings/' + royalBookingId, imran);
  check('manager cannot see other venue booking', r.status === 404);
  r = await call('GET', '/api/bookings/' + b1042.id, ali);
  check('booking detail has manager name', r.status === 200 && r.body.booking.managerName === 'Imran Siddiqui', r.body.booking && r.body.booking.managerName);

  console.log('\n# Viva demo: Ali accepts Shaan counter and pays');
  r = await call('POST', `/api/bookings/${b1042.id}/offer`, imran, { amount: 290000 });
  check('manager cannot counter on customer turn', r.status === 400);
  r = await call('POST', `/api/bookings/${b1042.id}/offer`, ali, { amount: 280000 });
  check('same price -> use accept', r.status === 400 && r.body.message.includes('Accept'));
  r = await call('POST', `/api/bookings/${b1042.id}/pay`, ali, { paymentMethod: 'JazzCash' });
  check('cannot pay before accept', r.status === 400);
  r = await call('POST', `/api/bookings/${b1042.id}/accept`, ali);
  check('ali accepts', r.status === 200 && r.body.booking.status === 'Accepted' && r.body.booking.advance === 70000 && r.body.booking.balance === 210000 && r.body.booking.canPay, r.body);
  r = await call('POST', `/api/bookings/${b1042.id}/pay`, ali, { paymentMethod: 'Cash' });
  check('bad payment method', r.status === 400);
  r = await call('POST', `/api/bookings/${b1042.id}/pay`, ali, { paymentMethod: 'JazzCash' });
  check('ali pays', r.status === 200 && r.body.booking.status === 'Confirmed' && r.body.booking.paymentMethod === 'JazzCash');
  r = await call('GET', '/api/manager/dashboard', imran);
  check('dashboard after payment', r.body.stats.advancesReceived === 217500 && r.body.stats.balanceToCollect === 427500 && r.body.stats.upcoming === 2 && r.body.stats.negotiating === 1, r.body.stats);

  console.log('\n# New request -> counter -> accept by manager');
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(4), guests: 200, amount: 260000 });
  check('taken date rejected', r.status === 400 && r.body.message.includes('already booked'), r.body);
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Party', eventDate: day(60), guests: 200, amount: 260000 });
  check('bad event type', r.status === 400);
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(60), guests: 50, amount: 260000 });
  check('guests below min', r.status === 400);
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(-1), guests: 200, amount: 260000 });
  check('past date', r.status === 400);
  r = await call('POST', '/api/bookings', imran, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(60), guests: 200, amount: 260000 });
  check('manager cannot request', r.status === 403);
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(60), guests: 200, amount: 260000 });
  check('ali requests day 60', r.status === 201 && r.body.booking.status === 'Requested' && r.body.booking.isManagerTurn, r.body);
  const aliNew = r.body.booking.id;
  r = await call('POST', '/api/bookings', ali, { venueId: shaanId, eventType: 'Mehndi', eventDate: day(60), guests: 200, amount: 260000 });
  check('duplicate request rejected', r.status === 400);
  r = await call('POST', '/api/bookings', tc, { venueId: shaanId, eventType: 'Walima', eventDate: day(60), guests: 300, amount: 250000 });
  check('test customer requests same day', r.status === 201);
  const tcNew = r.body.booking.id;
  r = await call('POST', `/api/bookings/${aliNew}/accept`, ali);
  check('cannot accept own offer', r.status === 400);
  r = await call('POST', `/api/bookings/${aliNew}/offer`, imran, { amount: 285000 });
  check('imran counters', r.status === 200 && r.body.booking.status === 'Negotiating' && r.body.booking.offers.length === 2);
  r = await call('POST', `/api/bookings/${aliNew}/offer`, ali, { amount: 270000 });
  check('ali counters back', r.status === 200 && r.body.booking.isManagerTurn);
  r = await call('POST', `/api/bookings/${aliNew}/accept`, imran);
  check('imran accepts 270000', r.status === 200 && r.body.booking.status === 'Accepted' && r.body.booking.agreedPrice === 270000 && r.body.booking.advance === 67500);
  r = await call('GET', `/api/bookings/${tcNew}`, tc);
  check('other request same day auto-declined', r.body.booking.status === 'Declined', r.body.booking.status);
  r = await call('GET', '/api/venues/' + shaanId, tc);
  check('accepted date now booked', r.body.venue.bookedDates.includes(day(60)));
  r = await call('POST', '/api/bookings', tc, { venueId: shaanId, eventType: 'Walima', eventDate: day(60), guests: 300, amount: 250000 });
  check('cannot request accepted date', r.status === 400);

  console.log('\n# Decline');
  r = await call('GET', '/api/bookings?status=Requested', imran);
  const usmanReq = r.body.bookings.find((b) => b.customerName === 'Usman Tariq');
  r = await call('POST', `/api/bookings/${usmanReq.id}/decline`, ali);
  check('customer cannot decline', r.status === 403);
  r = await call('POST', `/api/bookings/${usmanReq.id}/decline`, imran);
  check('manager declines', r.status === 200 && r.body.booking.status === 'Declined');
  r = await call('POST', `/api/bookings/${usmanReq.id}/decline`, imran);
  check('cannot decline twice', r.status === 400);

  console.log('\n# Review');
  r = await call('GET', '/api/bookings?status=Completed', ali);
  const noorBooking = r.body.bookings[0];
  r = await call('POST', `/api/bookings/${noorBooking.id}/review`, ali, { rating: 6, text: 'x' });
  check('bad rating', r.status === 400);
  r = await call('POST', `/api/bookings/${noorBooking.id}/review`, ali, { rating: 5, text: '' });
  check('empty review text', r.status === 400);
  r = await call('POST', `/api/bookings/${noorBooking.id}/review`, ali, { rating: 5, text: 'Wonderful birthday, great sound.' });
  check('review posted', r.status === 201 && r.body.booking.isReviewed === true && r.body.booking.canReview === false);
  r = await call('POST', `/api/bookings/${noorBooking.id}/review`, ali, { rating: 5, text: 'again' });
  check('only one review', r.status === 400);
  r = await call('GET', '/api/venues/' + noorId, ali);
  check('venue rating updated', r.body.venue.reviewCount === 3 && r.body.venue.rating === 4.7 && r.body.venue.reviews[0].customerName === 'Ali Raza', [r.body.venue.rating, r.body.venue.reviewCount]);
  r = await call('POST', `/api/bookings/${aliNew}/review`, ali, { rating: 5, text: 'x' });
  check('cannot review before event', r.status === 400);

  console.log('\n# Complete (manual)');
  r = await call('POST', `/api/bookings/${b1042.id}/complete`, imran);
  check('cannot complete future event', r.status === 400);

  console.log('\n# Chats');
  r = await call('GET', '/api/chats', ali);
  check('ali has 3 chats', r.body.count === 3, r.body.count);
  const c1 = r.body.chats.find((c) => c.venueName === 'Shaan Banquet Hall');
  check('chat shape', c1.messages.length === 3 && c1.unreadForCustomer === 1 && c1.managerName === 'Imran Siddiqui' && c1.lastText.startsWith('Sure'), c1);
  r = await call('GET', '/api/chats', imran);
  check('imran has 3 chats', r.body.count === 3, r.body.chats.map((c) => c.customerName));
  check('chats carry their booking code', r.body.chats.every((c) => !c.bookingId || String(c.bookingCode).startsWith('HM-')), r.body.chats.map((c) => c.bookingCode));
  r = await call('GET', '/api/chats?search=shaan', ali);
  check('chat search by venue name', r.body.count >= 1 && r.body.chats.every((c) => c.venueName === 'Shaan Banquet Hall'), r.body.chats && r.body.chats.map((c) => c.venueName));
  r = await call('GET', '/api/chats?page=2&limit=2', imran);
  check('chats page 2 (1 left)', r.body.count === 1 && r.body.meta.hasNext === false, r.body.meta);
  r = await call('GET', `/api/chats/${c1.id}`, ali);
  check('open chat marks read', r.status === 200 && r.body.chat.unreadForCustomer === 0);
  r = await call('POST', `/api/chats/${c1.id}/messages`, ali, { text: '  ' });
  check('empty message rejected', r.status === 400);
  r = await call('POST', `/api/chats/${c1.id}/messages`, ali, { text: 'Paid the advance, see you!' });
  check('ali sends message', r.status === 201 && r.body.chat.messages.length === 4 && r.body.chat.unreadForManager === 1 && r.body.chat.messages[3].byManager === false);
  r = await call('GET', `/api/chats/${c1.id}`, tc);
  check('stranger cannot read chat', r.status === 404);
  r = await call('POST', '/api/chats', tc, { bookingId: tcNew });
  check('open new chat from booking', r.status === 200 && r.body.chat.messages.length === 0 && r.body.chat.lastText === 'No messages yet');
  const newChat = r.body.chat.id;
  r = await call('POST', '/api/chats', imran, { bookingId: tcNew });
  check('manager opens same chat', r.status === 200 && r.body.chat.id === newChat);
  r = await call('POST', '/api/chats', imran, { bookingId: royalBookingId });
  check('manager cannot open chat of other venue', r.status === 404);
  r = await call('POST', `/api/chats/${newChat}/messages`, imran, { text: 'Sorry, that date got booked.' });
  check('manager sends', r.status === 201 && r.body.chat.unreadForCustomer === 1);
  r = await call('PATCH', `/api/chats/${newChat}/read`, tc);
  check('mark chat read', r.status === 200);
  r = await call('GET', '/api/chats', imran);
  check('newest chat first', r.body.chats[0].id === newChat, r.body.chats.map((c) => c.id));

  console.log('\n# Notifications');
  r = await call('GET', '/api/notifications', imran);
  const titles = r.body.notifications.map((n) => n.title);
  check('imran got new notifications', titles.includes('Advance received') && titles.includes('New booking request') && titles.includes('New review') === true && titles.includes('New message from Ali Raza'), titles.slice(0, 8));
  const unreadBefore = r.body.unreadCount;
  check('notifications have meta', typeof r.body.meta.hasNext === 'boolean', r.body.meta);
  const first = r.body.notifications[0];
  r = await call('PATCH', `/api/notifications/${first.id}/read`, imran);
  check('mark one read', r.status === 200 && r.body.notification.isUnread === false);
  r = await call('PATCH', `/api/notifications/${first.id}/read`, ali);
  check('cannot mark others notification', r.status === 404);
  r = await call('GET', '/api/notifications', imran);
  check('unread went down', r.body.unreadCount === unreadBefore - 1);
  r = await call('PATCH', '/api/notifications/read-all', imran);
  r = await call('GET', '/api/notifications', imran);
  check('all read', r.body.unreadCount === 0);
  r = await call('GET', '/api/notifications', tc);
  check('test customer got date not available + message', r.body.notifications.some((n) => n.title === 'Date not available') && r.body.notifications.some((n) => n.iconType === 'message' && n.chatId === newChat));
  r = await call('GET', '/api/notifications', ali);
  check('ali got offer accepted', r.body.notifications.some((n) => n.title === 'Offer accepted' && n.message.includes('Rs 2,70,000') && n.message.includes('Rs 67,500')), r.body.notifications.slice(0, 4).map((n) => n.message));

  console.log('\n# Manager venue setup (new manager)');
  r = await call('GET', '/api/manager/venue', nm);
  check('new venue not live', r.status === 200 && r.body.venue.isLive === false && r.body.venue.minGuests === 100 && r.body.features.includes('Marquee'), r.body);
  // A form that passes every check. Each test below changes one field.
  const lawn = {
    name: 'Test Lawn',
    area: 'DHA',
    address: 'Phase 6, DHA, Karachi',
    rent: 150000,
    minGuests: 100,
    maxGuests: 300,
    about: 'A green lawn with a marquee and lights for night events.',
    latitude: 24.8125,
    longitude: 67.0611,
    locationAddress: 'Phase 6, DHA, Karachi',
  };
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, area: 'Mars' });
  check('bad area', r.status === 400);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, address: '' });
  check('address required', r.status === 400 && r.body.message.includes('address'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, address: 'Phase 6' });
  check('address too short', r.status === 400 && r.body.message.includes('address'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, latitude: undefined, longitude: undefined });
  check('location required', r.status === 400 && r.body.message.includes('location'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, latitude: '24.81', longitude: '67.06' });
  check('location must be numbers', r.status === 400 && r.body.message.includes('location'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, latitude: 31.5204, longitude: 74.3587 });
  check('location outside Karachi', r.status === 400 && r.body.message.includes('Karachi'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, minGuests: 300, maxGuests: 100 });
  check('min > max', r.status === 400 && r.body.message.includes('guests'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, about: '' });
  check('about required', r.status === 400 && r.body.message.includes('at least'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, about: 'Nice lawn' });
  check('about too short', r.status === 400 && r.body.message.includes('at least'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, features: ['Valet'] });
  check('wrong feature for type', r.status === 400 && r.body.message.includes('Outdoor'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, rent: '1,50,000' });
  check('rent with commas rejected', r.status === 400 && r.body.message.includes('rent'), r.body.message);
  r = await call('PUT', '/api/manager/venue', nm, { ...lawn, features: ['Marquee', 'Lighting'] });
  check('save details (no photo -> not live)', r.status === 200 && r.body.venue.isLive === false && r.body.message.includes('photo') && r.body.venue.address === lawn.address && r.body.venue.latitude === lawn.latitude && r.body.venue.longitude === lawn.longitude && r.body.venue.locationAddress === lawn.locationAddress, r.body.message);
  r = await call('GET', `/api/venues/${shaanId}`, ali);
  check('other venues keep their own location', r.body.venue.latitude === shaan.latitude && r.body.venue.longitude === shaan.longitude && r.body.venue.latitude !== lawn.latitude, r.body.venue);
  form = new FormData();
  form.append('files', new Blob([png], { type: 'image/jpeg' }), 'a.jpg');
  form.append('files', new Blob([png], { type: 'image/jpeg' }), 'b.jpg');
  form.append('files', new Blob([fs.readFileSync(path.join(ASSETS, 'v1-video.mp4'))], { type: 'video/mp4' }), 'tour.mp4');
  r = await call('POST', '/api/manager/venue/media', nm, form, true);
  check('upload 2 photos + 1 video', r.status === 201 && r.body.venue.isLive === true && r.body.venue.photoCount === 2 && r.body.venue.videoCount === 1, r.body);
  const m = r.body.venue.media;
  check('titles + cover', m[0].title === 'Photo 1' && m[0].isCover && m[1].title === 'Photo 2' && m[2].title === 'tour.mp4' && m[2].isVideo, m);
  r = await call('PATCH', `/api/manager/venue/media/${m[2].id}/cover`, nm);
  check('video cannot be cover', r.status === 400);
  r = await call('PATCH', `/api/manager/venue/media/${m[1].id}/cover`, nm);
  check('set cover', r.status === 200 && r.body.venue.media[0].id === m[1].id && r.body.venue.coverUrl === m[1].url);
  r = await call('PATCH', `/api/manager/venue/media/${m[1].id}/cover`, imran);
  check('other manager cannot touch media', r.status === 404);
  form = new FormData();
  form.append('files', new Blob(['hello'], { type: 'text/plain' }), 'a.txt');
  r = await call('POST', '/api/manager/venue/media', nm, form, true);
  check('text file rejected', r.status === 400, r.body);
  form = new FormData();
  form.append('wrong', new Blob([png], { type: 'image/jpeg' }), 'a.jpg');
  r = await call('POST', '/api/manager/venue/media', nm, form, true);
  check('wrong field name', r.status === 400, r.body);
  r = await call('DELETE', `/api/manager/venue/media/${m[1].id}`, nm);
  check('delete cover -> next photo is cover', r.status === 200 && r.body.venue.media[0].id === m[0].id && r.body.venue.media[0].isCover && r.body.venue.isLive);
  r = await call('DELETE', `/api/manager/venue/media/${m[0].id}`, nm);
  check('delete last photo -> not live', r.status === 200 && r.body.venue.isLive === false && r.body.venue.coverUrl === null);
  const deletedFile = await fetch(BASE + m[0].url);
  check('deleted file is gone', deletedFile.status === 404);
  r = await call('GET', '/api/venues', ali);
  check('not-live venue not in search', !r.body.venues.find((v) => v.id === nmVenueId));
  form = new FormData();
  form.append('files', new Blob([png], { type: 'image/jpeg' }), 'c.jpg');
  r = await call('POST', '/api/manager/venue/media', nm, form, true);
  r = await call('GET', '/api/venues', ali);
  check('live again -> in search', !!r.body.venues.find((v) => v.id === nmVenueId));
  r = await call('GET', '/api/manager/dashboard', nm);
  check('empty dashboard', r.status === 200 && r.body.stats.advancesReceived === 0 && r.body.waitingForYou.length === 0);

  console.log(`\n${passed} passed, ${failed} failed`);
  console.log('The test changed the data. Run "npm run seed" to get the fresh demo data back.');
  process.exit(failed ? 1 : 0);
})().catch((error) => {
  console.log('\nThe test could not finish: ' + error.message);
  console.log('Is the server running (npm run dev) and was "npm run seed" run first?');
  process.exit(1);
});