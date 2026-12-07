// The same demo data as AppDataController in the Flutter app.
// Dates are counted from today, so the demo never goes out of date.
const { daysFromToday, dateTimeFromToday, shortDate, monthYear } = require('../utils/date_helper');

// key = a short name used below to link things together
const customers = [
  { key: 'ali', name: 'Ali Raza', email: 'ali@hallmate.pk', phone: '+92 300 1234567' },
  { key: 'usman', name: 'Usman Tariq', email: 'usman@hallmate.pk', phone: '+92 321 5550142' },
  { key: 'hira', name: 'Hira Ahmed', email: 'hira@hallmate.pk', phone: '+92 333 5550198' },
  { key: 'zainab', name: 'Zainab Malik', email: 'zainab@hallmate.pk', phone: '+92 345 5550177' },
  { key: 'faisal', name: 'Faisal Mehmood', email: 'faisal@hallmate.pk', phone: '+92 300 5550111' },
  { key: 'sana', name: 'Sana Khan', email: 'sana@hallmate.pk', phone: '+92 312 5550133' },
  { key: 'bilal', name: 'Bilal Khan', email: 'bilal@hallmate.pk', phone: '+92 300 5550166' },
  // People who left the older demo reviews
  { key: 'ayesha', name: 'Ayesha Noor', email: 'ayesha@hallmate.pk', phone: '+92 301 5550101' },
  { key: 'hamza', name: 'Hamza Qureshi', email: 'hamza@hallmate.pk', phone: '+92 301 5550102' },
  { key: 'maria', name: 'Maria Siddiqui', email: 'maria@hallmate.pk', phone: '+92 301 5550103' },
  { key: 'adeel', name: 'Adeel Shah', email: 'adeel@hallmate.pk', phone: '+92 301 5550104' },
  { key: 'taha', name: 'Taha Rizvi', email: 'taha@hallmate.pk', phone: '+92 301 5550105' },
  { key: 'mehwish', name: 'Mehwish Ali', email: 'mehwish@hallmate.pk', phone: '+92 301 5550106' },
  { key: 'fahad', name: 'Fahad Iqbal', email: 'fahad@hallmate.pk', phone: '+92 301 5550107' },
  { key: 'hinaj', name: 'Hina Javed', email: 'hina@hallmate.pk', phone: '+92 301 5550108' },
  { key: 'usama', name: 'Usama Khan', email: 'usama@hallmate.pk', phone: '+92 301 5550109' },
  { key: 'sara', name: 'Sara Ahmed', email: 'sara@hallmate.pk', phone: '+92 301 5550110' },
];

const managers = [
  { key: 'imran', name: 'Imran Siddiqui', email: 'imran@hallmate.pk', phone: '+92 321 7654321' },
  { key: 'kamran', name: 'Kamran Ali', email: 'kamran@hallmate.pk', phone: '+92 322 5550201' },
  { key: 'nadia', name: 'Nadia Hussain', email: 'nadia@hallmate.pk', phone: '+92 322 5550202' },
  { key: 'omar', name: 'Omar Farooq', email: 'omar@hallmate.pk', phone: '+92 322 5550203' },
  { key: 'saad', name: 'Saad Malik', email: 'saad@hallmate.pk', phone: '+92 322 5550204' },
  { key: 'rabia', name: 'Rabia Khan', email: 'rabia@hallmate.pk', phone: '+92 322 5550205' },
];

// media: [title, asset file]. The first photo is the cover.
const venues = [
  {
    key: 'v1',
    manager: 'imran',
    name: 'Shaan Banquet Hall',
    type: 'Banquet',
    area: 'Gulshan-e-Iqbal',
    address: 'Block 13-D, University Road, Karachi',
    latitude: 24.9178,
    longitude: 67.0972,
    locationAddress: 'University Road, Block 13-D, Gulshan-e-Iqbal, Karachi',
    rent: 300000,
    minGuests: 150,
    maxGuests: 500,
    about:
      'A family-friendly banquet hall with a separate family hall, on-site parking and room for up to 500 guests. ' +
      'Bring the caterer of your choice. Ideal for walimas, mehndis and office events.',
    features: ['Family hall', 'Parking', 'Generator'],
    photos: [
      'Main hall', 'Stage', 'Family hall', 'Entrance', 'Dining area', 'Bridal room', 'Lighting', 'Parking',
      'Lobby', 'Stage side', 'Table setup', 'Garden entry', 'Exterior', 'Waiting area', 'Night view',
    ],
    videos: [['Walkthrough video', 'v1-video.mp4']],
  },
  {
    key: 'v2',
    manager: 'kamran',
    name: 'Royal Palm Banquet',
    type: 'Banquet',
    area: 'Gulshan-e-Iqbal',
    address: 'Block 6, Rashid Minhas Road, Karachi',
    latitude: 24.9236,
    longitude: 67.0876,
    locationAddress: 'Rashid Minhas Road, Block 6, Gulshan-e-Iqbal, Karachi',
    rent: 250000,
    minGuests: 120,
    maxGuests: 400,
    about: 'A modern banquet with a separate family hall and a backup generator. Popular for mehndis and engagements.',
    features: ['Family hall', 'Generator'],
    photos: ['Main hall', 'Stage', 'Family hall'],
    videos: [],
  },
  {
    key: 'v3',
    manager: 'nadia',
    name: 'Al-Noor Banquet & Marquee',
    type: 'Banquet',
    area: 'Gulshan-e-Iqbal',
    address: 'Block 10-A, Main Rashid Minhas Road, Karachi',
    latitude: 24.9066,
    longitude: 67.0853,
    locationAddress: 'Main Rashid Minhas Road, Block 10-A, Gulshan-e-Iqbal, Karachi',
    rent: 220000,
    minGuests: 150,
    maxGuests: 600,
    about: 'A large hall with a marquee for bigger events and parking for 120 cars.',
    features: ['Parking', 'Generator'],
    photos: ['Main hall', 'Marquee', 'Parking'],
    videos: [],
  },
  {
    key: 'v4',
    manager: 'omar',
    name: 'Noor Ballroom',
    type: 'Ballroom',
    area: 'Clifton',
    address: 'Block 5, Clifton, Karachi',
    latitude: 24.8162,
    longitude: 67.0302,
    locationAddress: 'Block 5, Clifton, Karachi',
    rent: 450000,
    minGuests: 100,
    maxGuests: 350,
    about: 'An elegant ballroom with a fixed stage, a wooden dance floor, a full sound system and valet parking.',
    features: ['Stage', 'Sound system', 'Valet'],
    photos: ['Ballroom', 'Dance floor', 'Chandeliers'],
    videos: [['Ballroom tour', 'v4-video.mp4']],
  },
  {
    key: 'v5',
    manager: 'saad',
    name: 'Gulshan Garden Lawn',
    type: 'Outdoor',
    area: 'Gulshan-e-Iqbal',
    address: 'Block 3, Gulshan-e-Iqbal, Karachi',
    latitude: 24.9263,
    longitude: 67.0988,
    locationAddress: 'Block 3, Gulshan-e-Iqbal, Karachi',
    rent: 280000,
    minGuests: 200,
    maxGuests: 800,
    about: 'A green lawn for up to 800 guests. A covered marquee can be set up within 2 hours if rain is forecast.',
    features: ['Marquee', 'Generator', 'Lighting'],
    photos: ['Lawn', 'Marquee', 'Night lights'],
    videos: [],
  },
  {
    key: 'v6',
    manager: 'rabia',
    name: 'Seaside Garden Lawn',
    type: 'Outdoor',
    area: 'DHA',
    address: 'Phase 8, DHA, Karachi',
    latitude: 24.7884,
    longitude: 67.0719,
    locationAddress: 'Phase 8, DHA, Karachi',
    rent: 350000,
    minGuests: 300,
    maxGuests: 1000,
    about: 'A seaside lawn in DHA Phase 8 for big outdoor weddings.',
    features: ['Marquee', 'Generator', 'Lighting'],
    photos: ['Lawn', 'Sea view', 'Stage'],
    videos: [],
  },
];

// offers: [amount, byManager, days, hour, minute]
const bookings = [
  // ── Ali Raza's bookings (the demo customer) ──
  // Shaan sent a counter offer. Ali's turn.
  // If Ali accepts: price 2,80,000 -> advance 70,000, balance 2,10,000
  {
    key: 'aliShaan', customer: 'ali', venue: 'v1', eventType: 'Walima', days: 21, guests: 300,
    status: 'Negotiating',
    offers: [[250000, false, -2, 21, 14], [280000, true, -1, 11, 2]],
  },
  // Waiting for Royal Palm to reply
  {
    key: 'aliRoyal', customer: 'ali', venue: 'v2', eventType: 'Mehndi', days: 35, guests: 150,
    status: 'Requested',
    offers: [[230000, false, -1, 18, 40]],
  },
  // Paid: price 2,60,000 -> advance 65,000, balance 1,95,000
  {
    key: 'aliGarden', customer: 'ali', venue: 'v5', eventType: 'Barat', days: 48, guests: 220,
    status: 'Confirmed', paymentMethod: 'JazzCash',
    offers: [[240000, false, -9, 20, 5], [260000, true, -8, 10, 30]],
  },
  // Done, no review yet: price 4,20,000 -> advance 1,05,000
  {
    key: 'aliNoor', customer: 'ali', venue: 'v4', eventType: 'Birthday', days: -21, guests: 120,
    status: 'Completed', paymentMethod: 'Debit / credit card',
    offers: [[400000, false, -40, 19, 0], [420000, true, -39, 12, 15]],
  },

  // ── Other customers of Shaan Banquet Hall (for the demo manager) ──
  {
    key: 'usmanShaan', customer: 'usman', venue: 'v1', eventType: 'Barat', days: 34, guests: 400,
    status: 'Requested',
    offers: [[265000, false, -1, 23, 10]],
  },
  {
    key: 'hiraShaan', customer: 'hira', venue: 'v1', eventType: 'Mehndi', days: 28, guests: 180,
    status: 'Requested',
    offers: [[300000, false, -1, 20, 30]],
  },
  // Zainab answered Imran's counter. Imran's turn.
  {
    key: 'zainabShaan', customer: 'zainab', venue: 'v1', eventType: 'Birthday', days: 12, guests: 220,
    status: 'Negotiating',
    offers: [[240000, false, -3, 17, 0], [270000, true, -2, 10, 45], [255000, false, -1, 16, 20]],
  },
  // Paid: price 2,90,000 -> advance 72,500, balance 2,17,500
  {
    key: 'faisalShaan', customer: 'faisal', venue: 'v1', eventType: 'Mehndi', days: 4, guests: 250,
    status: 'Confirmed', paymentMethod: 'Easypaisa',
    offers: [[280000, false, -12, 19, 30], [290000, true, -11, 11, 0]],
  },
  // Done and reviewed: price 3,00,000 -> advance 75,000
  {
    key: 'sanaShaan', customer: 'sana', venue: 'v1', eventType: 'Walima', days: -18, guests: 400,
    status: 'Completed', paymentMethod: 'Bank transfer',
    offers: [[300000, false, -50, 20, 0]],
  },
  {
    key: 'bilalShaan', customer: 'bilal', venue: 'v1', eventType: 'Birthday', days: 16, guests: 200,
    status: 'Declined',
    offers: [[180000, false, -6, 15, 45]],
  },
];

// booking = the booking the review is about (empty for the older reviews)
const reviews = [
  {
    customer: 'sana', venue: 'v1', booking: 'sanaShaan', rating: 5, days: -16,
    eventLine: `Walima · ${monthYear(daysFromToday(-18))}`,
    text: 'The staff handled 400 guests without any delay. The family hall was a big plus.',
  },
  {
    customer: 'ayesha', venue: 'v1', rating: 4, days: -40, eventLine: 'Birthday · Oct 2026',
    text: 'Lovely décor and quick service. Booking through the app was easy.',
  },
  {
    customer: 'hamza', venue: 'v1', rating: 4, days: -70, eventLine: 'Mehndi · Sep 2026',
    text: 'Good hall, but the parking was full by 9 pm.',
  },
  {
    customer: 'maria', venue: 'v2', rating: 5, days: -40, eventLine: 'Mehndi · Oct 2026',
    text: 'Very helpful staff and a beautiful stage.',
  },
  {
    customer: 'adeel', venue: 'v2', rating: 4, days: -70, eventLine: 'Engagement · Sep 2026',
    text: 'Good value for the area.',
  },
  {
    customer: 'taha', venue: 'v3', rating: 4, days: -40, eventLine: 'Walima · Oct 2026',
    text: 'Plenty of space and easy parking.',
  },
  {
    customer: 'mehwish', venue: 'v4', rating: 5, days: -40, eventLine: 'Reception · Oct 2026',
    text: 'The lighting and sound were perfect.',
  },
  {
    customer: 'fahad', venue: 'v4', rating: 4, days: -70, eventLine: 'Corporate · Sep 2026',
    text: 'Great venue, valet was a little slow.',
  },
  {
    customer: 'hinaj', venue: 'v5', rating: 4, days: -40, eventLine: 'Mehndi · Oct 2026',
    text: 'Beautiful lights at night.',
  },
  {
    customer: 'usama', venue: 'v5', rating: 4, days: -70, eventLine: 'Barat · Sep 2026',
    text: 'The marquee kept everyone dry in the rain.',
  },
  {
    customer: 'sara', venue: 'v6', rating: 5, days: -40, eventLine: 'Walima · Oct 2026',
    text: 'The sea breeze made the evening perfect.',
  },
];

// messages: [text, byManager, days, hour, minute]
const chats = [
  {
    key: 'c1', customer: 'ali', venue: 'v1', booking: 'aliShaan', unreadForCustomer: 1,
    messages: [
      [`Assalam-o-Alaikum Ali! Thanks for your request for ${shortDate(daysFromToday(21))}.`, true, -2, 21, 30],
      ['Walaikum Assalam. Can the stage be white and gold?', false, -2, 21, 41],
      ['Sure, a white & gold stage is possible. I have sent you a new offer of Rs 2,80,000.', true, -1, 11, 5],
    ],
  },
  {
    key: 'c4', customer: 'hira', venue: 'v1', booking: 'hiraShaan', unreadForManager: 1,
    messages: [['Is there parking for 60 cars?', false, -1, 20, 35]],
  },
  {
    key: 'c2', customer: 'ali', venue: 'v2', booking: 'aliRoyal',
    messages: [
      ['Is the date still free?', false, -1, 18, 45],
      ['Yes, we can hold it for you until tomorrow.', true, -1, 19, 10],
    ],
  },
  {
    key: 'c5', customer: 'zainab', venue: 'v1', booking: 'zainabShaan',
    messages: [['Can you do Rs 2,55,000? That is my final offer.', false, -1, 16, 25]],
  },
  {
    key: 'c3', customer: 'ali', venue: 'v5', booking: 'aliGarden',
    messages: [
      ['The rain backup marquee is included.', true, -8, 10, 40],
      ['Great, thank you!', false, -8, 10, 52],
    ],
  },
];

// user = who sees it. time: [days, hour, minute]
const notifications = [
  // ── Ali Raza (customer) ──
  {
    user: 'ali', iconType: 'request', title: 'Request sent',
    message: 'Your request to Royal Palm Banquet is waiting for a reply.',
    time: [-1, 18, 40], isUnread: false, booking: 'aliRoyal',
  },
  {
    user: 'ali', iconType: 'message', title: 'New message from Shaan Banquet Hall',
    message: '“Sure, a white & gold stage is possible.”',
    time: [-1, 11, 5], chat: 'c1',
  },
  {
    user: 'ali', iconType: 'counter', title: 'New counter offer',
    message: `Shaan Banquet Hall offered Rs 2,80,000 for ${shortDate(daysFromToday(21))}.`,
    time: [-1, 11, 2], booking: 'aliShaan',
  },
  {
    user: 'ali', iconType: 'payment', title: 'Booking confirmed',
    message: 'Gulshan Garden Lawn received your Rs 65,000 advance.',
    time: [-8, 11, 0], isUnread: false, booking: 'aliGarden',
  },
  {
    user: 'ali', iconType: 'review', title: 'How was your event?',
    message: 'Rate Noor Ballroom and help other families choose.',
    time: [-20, 10, 0], isUnread: false, booking: 'aliNoor',
  },

  // ── Imran Siddiqui (manager of Shaan Banquet Hall) ──
  {
    user: 'imran', iconType: 'request', title: 'New booking request',
    message: 'Usman Tariq · Barat · 400 guests · offered Rs 2,65,000.',
    time: [-1, 23, 10], booking: 'usmanShaan',
  },
  {
    user: 'imran', iconType: 'message', title: 'New message from Hira Ahmed',
    message: '“Is there parking for 60 cars?”',
    time: [-1, 20, 35], chat: 'c4',
  },
  {
    user: 'imran', iconType: 'request', title: 'New booking request',
    message: 'Hira Ahmed · Mehndi · 180 guests · offered Rs 3,00,000.',
    time: [-1, 20, 30], booking: 'hiraShaan',
  },
  {
    user: 'imran', iconType: 'counter', title: 'New counter offer',
    message: `Zainab Malik offered Rs 2,55,000 for ${shortDate(daysFromToday(12))}.`,
    time: [-1, 16, 20], booking: 'zainabShaan',
  },
  {
    user: 'imran', iconType: 'payment', title: 'Advance received',
    message: `Faisal Mehmood paid Rs 72,500 for ${shortDate(daysFromToday(4))}.`,
    time: [-11, 11, 30], isUnread: false, booking: 'faisalShaan',
  },
  {
    user: 'imran', iconType: 'review', title: 'New review',
    message: 'Sana Khan rated your venue 5 stars.',
    time: [-16, 10, 0], isUnread: false, booking: 'sanaShaan',
  },
];

// Ali's hearts
const favourites = [
  { customer: 'ali', venue: 'v1' },
  { customer: 'ali', venue: 'v2' },
  { customer: 'ali', venue: 'v4' },
];

module.exports = {
  customers,
  managers,
  venues,
  bookings,
  reviews,
  chats,
  notifications,
  favourites,
  dateTimeFromToday,
  daysFromToday,
};
