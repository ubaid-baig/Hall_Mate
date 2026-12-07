# Hall Mate backend

The server for the Hall Mate Flutter app, built with **Node.js + Express + MongoDB + Mongoose**.
(Mongoose is an ODM, the MongoDB version of an ORM: each model file describes one collection, like a Dart model.)

It does everything the app's `AppDataController` does with dummy data, but saves it in a real database that both phones share:

- Sign up, login, "keep me logged in" (token), profile, profile photo, change password, forgot password
- Customers: search and filter venues, venue details with free/booked dates, favourites (hearts)
- Bookings: request, counter offers both ways, accept, decline, pay the 25% advance, write a review
- Managers: venue details form, photo and video upload, set cover, delete, dashboard numbers
- Chat between a customer and a venue, with unread counts
- Notifications for every event (request, counter, accepted, declined, payment, review, message)
- Demo data that matches the Flutter dummy data exactly (Ali, Imran, Shaan Banquet Hall and the rest)

---

## 1. Setup (Windows)

You already have **Node.js 24**, **MongoDB Community Server** (running on `localhost:27017`), **Compass** and **ngrok**.

### Put the backend in your project
1. Stop the server (**Ctrl + C**).
2. Unzip so the files go into `D:\DSTP\hall_mate\backend`. When Windows asks, choose **Replace the files**.
   Your `.env` is not in the zip, so it stays as it is.

### Check `.env`
It should have these 3 lines (yours already does):
```
PORT=3000
MONGO_URI=mongodb://127.0.0.1:27017/hall_mate
JWT_SECRET=your long random text
```

### Install, add the demo data, start
In Android Studio's terminal:
```
cd backend
npm install
npm run seed
npm run dev
```
You should see:
```
MongoDB connected
Server running on http://localhost:3000
```
`npm run seed` fills the `hall_mate` database with the demo data.
**It deletes everything first**, so run it again whenever you want a fresh demo (for example, right before the viva).

`npm run dev` restarts the server when you save a file. After changing `.env`, stop it and start it again.

### Test every API (second terminal)
With the server running, open a second terminal tab:
```
cd backend
npm test
```
It runs about 143 checks (login, search, the whole booking flow, chat, uploads...) and prints `ok` or `FAIL` for each.
The test changes the data, so run `npm run seed` again afterwards.

### Share it with ngrok (another terminal)
```
ngrok http 3000
```

### See the data
Open **Compass → localhost:27017 → hall_mate** and click a collection (users, venues, bookings, ...).

---

## 2. Demo accounts

Password for **every** account: `12345678`

| Who | Email | Notes |
|---|---|---|
| Customer | `ali@hallmate.pk` | Ali Raza. 4 bookings, 3 chats, 3 saved venues |
| Manager | `imran@hallmate.pk` | Imran Siddiqui, Shaan Banquet Hall |
| Other managers | `kamran@`, `nadia@`, `omar@`, `saad@`, `rabia@` (all `@hallmate.pk`) | One venue each |
| Other customers | `usman@`, `hira@`, `zainab@`, `faisal@`, `sana@`, `bilal@` (all `@hallmate.pk`) | Shaan's other customers |

Imran's dashboard after the seed: **2 new requests, 2 negotiating, 1 upcoming, Rs 1,47,500 advances received, Rs 2,17,500 to collect**.
After Ali accepts Rs 2,80,000 and pays: Rs 2,17,500 received, Rs 4,27,500 to collect, 2 upcoming.

---

## 3. Folder structure (MVC, like the Flutter app)

```
backend/
├── config/
│   └── database.js           Connects Mongoose to MongoDB (reads MONGO_URI from .env)
├── models/                   One file per collection (like the Dart models)
│   ├── index.js              Exports every model
│   ├── user_model.js         users (favourites are saved inside the user)
│   ├── venue_model.js        venues (photos and videos are saved inside the venue)
│   ├── booking_model.js      bookings (the offers are saved inside the booking)
│   ├── review_model.js       reviews
│   ├── chat_model.js         chats
│   ├── message_model.js      messages
│   ├── notification_model.js notifications
│   └── counter_model.js      counters (the next booking number: HM-1001, HM-1002, ...)
├── controllers/              The logic (like the GetX controllers)
├── routes/                   Which address runs which controller function
├── middleware/
│   ├── auth_middleware.js    Checks the token; onlyCustomer / onlyManager
│   ├── upload_middleware.js  Saves uploaded photos and videos (multer)
│   └── error_middleware.js   One place that turns every error into JSON
├── utils/
│   ├── options.js            Areas, venue types, features, event types, payment methods
│   ├── money.js              rupees(), advanceOf(), balanceOf()
│   ├── date_helper.js        Dates like "Sat 19 Dec"
│   ├── formatters.js         Database documents -> JSON for the app
│   ├── venue_helpers.js      Venue JSON, cover, live check, rating
│   ├── booking_number.js     The next booking number
│   ├── notify.js             Saves a notification
│   └── complete_past_events.js  Confirmed + date passed -> Completed
├── seed/                     npm run seed (demo data + demo photos and videos)
├── tests/api_test.js         npm test (checks every API)
├── uploads/                  Uploaded photos and videos are saved here
├── postman/                  Postman collection to test every API by hand
├── server.js                 Starts everything
└── .env                      Your settings (never pushed to GitHub)
```

---

## 4. The rules (same as the Flutter app)

**Status flow:** `Requested → Negotiating → Accepted → Confirmed → Completed` (or `Declined` by the manager)

| Rule | Where |
|---|---|
| Whose turn: if the latest offer is from the customer, the manager answers, and the other way round | `isMyTurn()` in `booking_controller.js` |
| Sending the same price as the latest offer is refused ("tap Accept instead") | `sendOffer` |
| Advance = price ÷ 4 (no decimals), balance = price − advance | `utils/money.js` |
| A date is **taken** once a booking is Accepted, Confirmed or Completed | `DATE_TAKEN_STATUSES` in `utils/options.js` |
| When an offer is accepted, other open requests for the same venue and day are declined automatically | `acceptOffer` |
| Only the manager can decline | `booking_routes.js` |
| Advances received = advances of Confirmed + Completed bookings; to collect = balances of Confirmed | `dashboard_controller.js` |
| A venue is **live** (customers can see it) once it has a rent, an area and at least one photo | `updateLiveStatus()` in `venue_helpers.js` |
| The cover is the first photo; deleting the cover makes the next photo the cover | `media_controller.js` |
| A Confirmed booking whose date has passed becomes Completed (server start + every hour) and the customer is asked for a review | `complete_past_events.js` |

---

## 5. API list

🔒 = needs the header `Authorization: Bearer <token>` (the token comes from login or sign up).
Every error comes back as `{ "message": "..." }` with a status code: 400 wrong input, 401 not logged in, 403 wrong role, 404 not found, 409 date just taken, 500 server problem.
Ids are MongoDB ids, like `"674a1f0c9b1e8a0012345678"`.

### Auth — `/api/auth`
| Method | Address | Body | Answer |
|---|---|---|---|
| POST | `/signup` | `name, email, phone, password, role` (`customer` or `manager`), and for a manager `venueName, venueType` | `token, user` |
| POST | `/login` | `email, password` | `token, user` |
| POST | `/forgot-password` | `email` | `message` (+ `devCode` while testing) |
| POST | `/reset-password` | `email, code, newPassword` | `message` |
| GET 🔒 | `/me` | | `user` |
| PUT 🔒 | `/me` | `name`, `phone` | `user` |
| POST 🔒 | `/me/photo` | form-data, field `photo` | `user` |
| PUT 🔒 | `/change-password` | `currentPassword, newPassword` | `message` |

`user` = `{ id, name, email, phone, role, photoUrl, venueId }`. `venueId` is the manager's venue (null for a customer).

There is no email service yet, so the forgot-password code is printed in the server terminal and sent back as `devCode`.

### Lists — `/api/options` (no login)
`GET /api/options` → `areas, venueTypes, featuresByType, filterAmenities, eventTypes, paymentMethods, bookingStatuses`

### Pages (page, limit, meta)
Every list (venues, bookings, chats, notifications) can be asked for page by page: add `?page=1&limit=10`.
The answer then has a `meta` part: `{ page, limit, total, hasNext }`. `hasNext: true` = there is another page.
No `page` = page 1, no `limit` = 50 (50 is also the most you can ask for).

### Venues 🔒 — `/api/venues`
| Method | Address | Answer |
|---|---|---|
| GET | `/` with any of `?search=&type=&area=&date=2026-12-19&guests=&maxRent=&features=Parking,Generator&sort=price_low` | `count, venues, meta` (live venues only) |
| GET | `/:id` | `venue` |

`sort` can be `price_low`, `price_high` or `newest` (default: best rated first). `date` keeps only venues that are free that day.

### Favourites 🔒 customer — `/api/favourites`
| Method | Address | Answer |
|---|---|---|
| GET | `/?type=Banquet` (type is optional) | `count, venues` |
| POST | `/:venueId` | `isFavourite` (tap the heart: saves or removes) |

### Bookings 🔒 — `/api/bookings`
| Method | Address | Who | Body |
|---|---|---|---|
| POST | `/` | customer | `venueId, eventType, eventDate, guests, amount` |
| GET | `/?status=Requested&page=1&limit=10` | both | (`status` is optional, `All` = everything). Answer: `count, bookings, counts, meta` — `counts` = the number for each status chip |
| GET | `/:id` | both | |
| POST | `/:id/offer` | both, on their turn | `amount` |
| POST | `/:id/accept` | both, on their turn | |
| POST | `/:id/decline` | manager | |
| POST | `/:id/pay` | customer | `paymentMethod` (`Debit / credit card`, `JazzCash`, `Easypaisa`, `Bank transfer`) |
| POST | `/:id/review` | customer, after the event | `rating` (1–5), `text` (up to 500 letters) |
| POST | `/:id/complete` | manager, on/after the event day | (optional, the server does it by itself) |

Every booking action answers with `message` and the updated `booking`. `GET /:id` and the actions also send `managerName` (the detail screens show it).

### Manager 🔒 manager — `/api/manager`
| Method | Address | Body | Answer |
|---|---|---|---|
| GET | `/dashboard` | | `venue, stats, waitingForYou, unreadNotifications` |
| GET | `/venue` | | `venue, features` (the 3 switches for this venue type) |
| PUT | `/venue` | `name, area, address, latitude, longitude, locationAddress, rent, minGuests, maxGuests, about, features` | `venue` |
| POST | `/venue/media` | form-data, field `files` (up to 10 photos/videos, 50 MB each) | `venue` |
| PATCH | `/venue/media/:mediaId/cover` | | `venue` |
| DELETE | `/venue/media/:mediaId` | | `venue` |

`stats` = `{ newRequests, negotiating, upcoming, advancesReceived, balanceToCollect }`

### Chats 🔒 — `/api/chats`
| Method | Address | Body | Answer |
|---|---|---|---|
| GET | `/?search=shaan&page=1&limit=10` | | `count, chats, meta` (newest first, with messages). `search` = venue name (customer) or customer name (manager) |
| POST | `/` | `bookingId` | `chat` (finds the chat for this booking, or makes a new one) |
| GET | `/:id` | | `chat` (also marks it as read for you) |
| PATCH | `/:id/read` | | `message` |
| POST | `/:id/messages` | `text` | `chat` |

Every `chat` also carries its booking: `bookingId, bookingCode, bookingDate, bookingStatus` (for the strip at the top of the chat room).

### Notifications 🔒 — `/api/notifications`
| Method | Address | Answer |
|---|---|---|
| GET | `/?page=1&limit=10` | `unreadCount, notifications, meta` (newest first) |
| PATCH | `/:id/read` | `notification` |
| PATCH | `/read-all` | `message` |

### Files
Photos and videos are served from `/uploads/...`. A `url` like `/uploads/venues/seed-v1-01.jpg` becomes
`https://your-name.ngrok-free.dev/uploads/venues/seed-v1-01.jpg` in the app.

---

## 6. What the JSON looks like

**Booking** (field names follow `BookingModel`):
```json
{
  "id": "674a1f0c9b1e8a0012345678", "code": "HM-1001",
  "venueId": "674a1f0c9b1e8a00123456aa", "venueName": "Shaan Banquet Hall", "venueCoverUrl": "/uploads/venues/seed-v1-01.jpg",
  "customerId": "674a1f0c9b1e8a00123456bb", "customerName": "Ali Raza", "customerPhone": "+92 300 1234567",
  "eventType": "Walima", "eventDate": "2026-12-21", "guests": 300, "listedRent": 300000,
  "status": "Negotiating",
  "offers": [
    { "id": "674a...01", "amount": 250000, "byManager": false, "sentAt": "2026-11-28T16:14:00.000Z" },
    { "id": "674a...02", "amount": 280000, "byManager": true,  "sentAt": "2026-11-29T06:02:00.000Z" }
  ],
  "latestOffer": 280000, "agreedPrice": null, "advance": 70000, "balance": 210000,
  "paymentMethod": "", "paidAt": null, "isReviewed": false,
  "isManagerTurn": false, "isCustomerTurn": true,
  "canCounter": true, "canAccept": true, "canDecline": false, "canPay": false, "canReview": false,
  "requestedOn": "2026-11-28T16:14:00.000Z"
}
```

**Venue** (field names follow `VenueModel`, `MediaModel`, `ReviewModel`):
```json
{
  "id": "674a1f0c9b1e8a00123456cc", "name": "Royal Palm Banquet", "type": "Banquet", "area": "Gulshan-e-Iqbal",
  "address": "Block 6, Rashid Minhas Road, Karachi", "latitude": 24.9236, "longitude": 67.0876, "locationAddress": "Rashid Minhas Road, Block 6, Gulshan-e-Iqbal, Karachi", "rent": 250000, "minGuests": 120, "maxGuests": 400,
  "about": "...", "features": ["Family hall", "Generator"], "managerName": "Kamran Ali", "isLive": true,
  "coverUrl": "/uploads/venues/seed-v2-01.jpg", "rating": 4.5, "reviewCount": 2,
  "photoCount": 3, "videoCount": 0, "isFavourite": true, "bookedDates": [],
  "media": [{ "id": "674a...11", "title": "Main hall", "isVideo": false, "url": "/uploads/venues/seed-v2-01.jpg", "isCover": true }],
  "reviews": [{ "id": "674a...21", "customerName": "Maria Siddiqui", "eventLine": "Mehndi · Oct 2026", "rating": 5, "text": "..." }]
}
```

**Chat** (follows `ChatModel` / `MessageModel`):
```json
{
  "id": "674a...31", "venueId": "674a...cc", "venueName": "Royal Palm Banquet", "venueCoverUrl": "/uploads/venues/seed-v2-01.jpg",
  "managerName": "Kamran Ali", "customerName": "Ali Raza", "bookingId": "674a...41",
  "unreadForCustomer": 0, "unreadForManager": 0,
  "lastText": "Yes, we can hold it for you until tomorrow.", "lastTime": "2026-11-29T14:10:00.000Z",
  "messages": [{ "id": "674a...51", "text": "Is the date still free?", "byManager": false, "sentAt": "2026-11-29T13:45:00.000Z" }]
}
```

**Notification** (follows `NotificationModel`):
```json
{ "id": "674a...61", "iconType": "request", "title": "Request sent", "message": "Your request to Royal Palm Banquet is waiting for a reply.",
  "isUnread": false, "bookingId": "674a...41", "chatId": null, "createdAt": "2026-11-29T13:40:00.000Z" }
```

---

## 7. Notes for connecting Flutter

- **Base URL:** your ngrok link, for example `https://hardness-doozy-helping.ngrok-free.dev`. Put it in your API constants class.
- **ngrok header:** add `'ngrok-skip-browser-warning': 'true'` to every request (and to `Image.network(..., headers: ...)`), so ngrok never sends its warning page instead of JSON.
- **Token:** save `token` with shared_preferences after login (this replaces `savedEmail`). Send it as `Authorization: Bearer <token>`. On the splash screen, call `GET /api/auth/me`: 200 = open home, 401 = open Login.
- **Role:** the server says `customer` / `manager` (the dummy accounts said `Customer` / `Venue manager`).
- **Ids are text**, so your models' `String id` fields stay as they are. Show `code` (`HM-1001`) as the booking id on screen.
- **Dates:** `eventDate` is `"2026-12-21"` and times are like `"2026-11-29T06:02:00.000Z"`. Use `DateTime.parse(...)` and `.toLocal()` for times. Build TODAY / YESTERDAY / EARLIER from `createdAt`.
- **Photos:** `photoStyle` is not needed any more. Show `Image.network(baseUrl + url)`.
- **Uploads:** use `http.MultipartRequest` with the field name `files` (venue media) or `photo` (profile).

---

## 8. Collections in MongoDB

```
users          { name, email, phone, password, role, photoUrl, favourites: [venue ids] }
venues         { manager, name, type, area, address, rent, minGuests, maxGuests, about, features,
                 media: [ { title, isVideo, url, isCover } ], coverUrl, rating, reviewCount, isLive }
bookings       { number, customer, venue, eventType, eventDate, guests, listedRent, status,
                 offers: [ { amount, byManager, sentAt } ], agreedPrice, advanceAmount, balanceAmount,
                 paymentMethod, paidAt, isReviewed }
reviews        { venue, customer, booking, eventLine, rating, text }
chats          { customer, manager, venue, booking, unreadForCustomer, unreadForManager, lastMessageAt }
messages       { chat, text, byManager }
notifications  { user, iconType, title, message, isUnread, booking, chat }
counters       { _id: "booking", value }
```
Things that always belong to one parent are saved **inside** it (a venue's photos, a booking's offers, a user's hearts).
Things that grow without limit or are shared are their **own collection** (messages, reviews, notifications).
