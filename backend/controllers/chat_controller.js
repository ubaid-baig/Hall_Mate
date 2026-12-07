const { Chat, Message, Booking, Venue, User } = require('../models');
const { chatToJson } = require('../utils/formatters');
const { readPage, pageMeta } = require('../utils/paging');
const { isFilled, isValidId, escapeRegex } = require('../utils/validators');
const { MESSAGE_MAX_LENGTH } = require('../utils/options');
const notify = require('../utils/notify');

// Fills in the names the app shows with a chat
function withDetails(query) {
  return query
    .populate('venue', 'name coverUrl')
    .populate('customer', 'name')
    .populate('manager', 'name')
    .populate('booking', 'number eventDate status');
}

// Finds a chat that belongs to this user
async function findMyChat(chatId, user) {
  if (!isValidId(chatId)) {
    return null;
  }

  const chat = await withDetails(Chat.findById(chatId));
  if (!chat) {
    return null;
  }

  const me = String(user._id);
  if (String(chat.customer._id) === me || String(chat.manager._id) === me) {
    return chat;
  }
  return null;
}

// The chat is opened: this user's unread number goes back to 0
async function markReadFor(chat, user) {
  if (user.role === 'manager') {
    chat.unreadForManager = 0;
  } else {
    chat.unreadForCustomer = 0;
  }
  await chat.save();
}

async function sendChat(res, chat, message, statusCode) {
  const messages = await Message.find({ chat: chat._id }).sort({ createdAt: 1, _id: 1 });
  res.status(statusCode || 200).json({ message: message, chat: chatToJson(chat, messages) });
}

// GET /api/chats?search=shaan&page=1&limit=10  (newest chat first)
// search = the venue's name (customer) or the customer's name (manager)
async function getMyChats(req, res) {
  const { page, limit, skip } = readPage(req.query);
  const filter = req.user.role === 'manager' ? { manager: req.user._id } : { customer: req.user._id };

  if (req.query.search && req.query.search.trim() !== '') {
    const pattern = { $regex: escapeRegex(req.query.search.trim()), $options: 'i' };
    if (req.user.role === 'manager') {
      const people = await User.find({ name: pattern }).select('_id');
      filter.customer = { $in: people.map((person) => person._id) };
    } else {
      const venues = await Venue.find({ name: pattern }).select('_id');
      filter.venue = { $in: venues.map((venue) => venue._id) };
    }
  }

  const total = await Chat.countDocuments(filter);
  const chats = await withDetails(Chat.find(filter)).sort({ lastMessageAt: -1, _id: -1 }).skip(skip).limit(limit);

  const chatIds = chats.map((chat) => chat._id);
  const messages = await Message.find({ chat: { $in: chatIds } }).sort({ createdAt: 1, _id: 1 });

  const list = chats.map((chat) =>
    chatToJson(chat, messages.filter((message) => String(message.chat) === String(chat._id)))
  );

  res.json({ count: list.length, chats: list, meta: pageMeta(page, limit, total) });
}

// POST /api/chats  { bookingId }
// Finds the chat between this booking's customer and venue.
// If they never talked, a new empty chat is made. Works for both sides.
async function openChatForBooking(req, res) {
  const { bookingId } = req.body;
  const booking = isValidId(bookingId) ? await Booking.findById(bookingId).populate('venue', 'manager') : null;

  const me = String(req.user._id);
  const isMine = booking && (String(booking.customer) === me || String(booking.venue.manager) === me);
  if (!isMine) {
    return res.status(404).json({ message: 'Booking not found' });
  }

  let chat = await Chat.findOne({ customer: booking.customer, venue: booking.venue._id });
  if (!chat) {
    chat = await Chat.create({
      customer: booking.customer,
      manager: booking.venue.manager,
      venue: booking.venue._id,
      booking: booking._id,
    });
  }

  const fullChat = await findMyChat(String(chat._id), req.user);
  await markReadFor(fullChat, req.user);
  await sendChat(res, fullChat, 'Chat opened');
}

// GET /api/chats/:id  (also marks it as read)
async function getChat(req, res) {
  const chat = await findMyChat(req.params.id, req.user);
  if (!chat) {
    return res.status(404).json({ message: 'Chat not found' });
  }

  await markReadFor(chat, req.user);
  await sendChat(res, chat);
}

// PATCH /api/chats/:id/read
async function markChatRead(req, res) {
  const chat = await findMyChat(req.params.id, req.user);
  if (!chat) {
    return res.status(404).json({ message: 'Chat not found' });
  }

  await markReadFor(chat, req.user);
  res.json({ message: 'Chat marked as read' });
}

// POST /api/chats/:id/messages  { text }
async function sendMessage(req, res) {
  const chat = await findMyChat(req.params.id, req.user);
  if (!chat) {
    return res.status(404).json({ message: 'Chat not found' });
  }

  const { text } = req.body;
  if (!isFilled(text)) {
    return res.status(400).json({ message: 'Nothing typed, nothing to send' });
  }
  if (text.length > MESSAGE_MAX_LENGTH) {
    return res.status(400).json({ message: `A message can be up to ${MESSAGE_MAX_LENGTH} letters` });
  }

  const byManager = req.user.role === 'manager';
  const cleanText = text.trim();

  const message = await Message.create({ chat: chat._id, text: cleanText, byManager: byManager });

  chat.lastMessageAt = message.createdAt;
  if (byManager) {
    chat.unreadForCustomer = chat.unreadForCustomer + 1;
  } else {
    chat.unreadForManager = chat.unreadForManager + 1;
  }
  await chat.save();

  if (byManager) {
    await notify(chat.customer._id, 'message', `New message from ${chat.venue.name}`, `“${cleanText}”`, {
      chatId: chat._id,
    });
  } else {
    await notify(chat.manager._id, 'message', `New message from ${chat.customer.name}`, `“${cleanText}”`, {
      chatId: chat._id,
    });
  }

  await sendChat(res, chat, 'Message sent', 201);
}

module.exports = { getMyChats, openChatForBooking, getChat, markChatRead, sendMessage };
