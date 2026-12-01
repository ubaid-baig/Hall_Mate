import 'dart:async';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/booking_model.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/model/notification_model.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/utils/app_format.dart';

// ══════════════════════════════════════════════════════════════
// The ONE place where Hall Mate keeps its data.
//
// Created once in main.dart. Every list is filled from the server after
// login (loadAll) and filled again every 10 seconds, so a change made
// on one phone shows on the other phone too.
// Every action sends a request to the server first, then updates the list.
// ══════════════════════════════════════════════════════════════
class AppDataController extends GetxController {
  final ApiController api = ApiController();

  RxList<VenueModel> venues = <VenueModel>[].obs;
  RxList<BookingModel> bookings = <BookingModel>[].obs;
  RxList<ChatModel> chats = <ChatModel>[].obs;
  RxList<NotificationModel> notifications = <NotificationModel>[].obs;

  // The areas of Karachi a venue can be in.
  // Home ("Near you") and the manager's venue form use the same list.
  List<String> areas = [
    'Gulshan-e-Iqbal',
    'Clifton',
    'DHA',
    'North Nazimabad',
    'PECHS',
    'Bahadurabad',
  ];

  bool isManagerSide = false;
  Timer? refreshTimer;
  bool isRefreshing = false;

  // A date [days] after today (a minus number = before today)
  DateTime day(int days) {
    final DateTime today = AppFormat.today();
    return DateTime(today.year, today.month, today.day + days);
  }

  // DateTime -> "2026-12-19" (the date format the server uses)
  String apiDate(DateTime d) {
    final String month = d.month.toString().padLeft(2, '0');
    final String dayOfMonth = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$dayOfMonth';
  }

  // ════════════════════════ LOAD ════════════════════════

  // Called right after login: fills every list, then keeps them fresh
  Future<void> loadAll(bool forManager) async {
    isManagerSide = forManager;
    await loadVenues();
    await loadBookings();
    await loadChats();
    await loadNotifications();
    startAutoRefresh();
  }

  // Every 10 seconds, ask the server for the newest data
  void startAutoRefresh() {
    refreshTimer?.cancel();
    refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      refreshAll();
    });
  }

  Future<void> refreshAll() async {
    if (isRefreshing) {
      return;
    }
    isRefreshing = true;
    await loadVenues();
    await loadBookings();
    await loadChats();
    await loadNotifications();
    isRefreshing = false;
  }

  // Logout: stop refreshing and empty every list
  void clearAll() {
    refreshTimer?.cancel();
    refreshTimer = null;
    venues.clear();
    bookings.clear();
    chats.clear();
    notifications.clear();
  }

  // Customer: every live venue. Manager: her own venue.
  Future<void> loadVenues() async {
    if (isManagerSide) {
      var response = await api.get(url: ApiConstants.managerVenueApi, isToken: true);
      if (response.$1 == 200) {
        var json = ApiController.readJson(response.$2);
        venues.assignAll([VenueModel.fromJson(json['venue'])]);
      }
    } else {
      var response = await api.get(url: ApiConstants.venuesApi, isToken: true);
      if (response.$1 == 200) {
        var json = ApiController.readJson(response.$2);
        List<VenueModel> list = [];
        for (var item in json['venues']) {
          list.add(VenueModel.fromJson(item));
        }
        venues.assignAll(list);
      }
    }
  }

  // Customer: her bookings. Manager: her venue's bookings.
  Future<void> loadBookings() async {
    var response = await api.get(url: ApiConstants.bookingsApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      List<BookingModel> list = [];
      for (var item in json['bookings']) {
        list.add(BookingModel.fromJson(item));
      }
      bookings.assignAll(list);
    }
  }

  Future<void> loadChats() async {
    var response = await api.get(url: ApiConstants.chatsApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      List<ChatModel> list = [];
      for (var item in json['chats']) {
        list.add(ChatModel.fromJson(item));
      }
      chats.assignAll(list);
    }
  }

  Future<void> loadNotifications() async {
    var response = await api.get(url: ApiConstants.notificationsApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      List<NotificationModel> list = [];
      for (var item in json['notifications']) {
        list.add(NotificationModel.fromJson(item));
      }
      notifications.assignAll(list);
    }
  }

  // ════════════════════════ FIND ════════════════════════

  VenueModel venueById(String id) {
    for (var venue in venues) {
      if (venue.id == id) {
        return venue;
      }
    }
    return VenueModel.empty(id);
  }

  // Works with the booking number (HM-1042) or the server's id
  BookingModel bookingById(String id) {
    for (var booking in bookings) {
      if (booking.id == id || booking.serverId == id) {
        return booking;
      }
    }
    return BookingModel.empty(id);
  }

  ChatModel chatById(String id) {
    for (var chat in chats) {
      if (chat.id == id) {
        return chat;
      }
    }
    return ChatModel.empty(id);
  }

  // Only the venues customers can see (setup finished)
  List<VenueModel> liveVenues() {
    List<VenueModel> result = [];
    for (var venue in venues) {
      if (venue.isLive) {
        result.add(venue);
      }
    }
    return result;
  }

  // The server only sends the logged-in customer's own bookings,
  // so the whole list is theirs.
  List<BookingModel> bookingsOfCustomer(String customerName) {
    return List<BookingModel>.from(bookings);
  }

  List<BookingModel> bookingsOfVenue(String venueId) {
    List<BookingModel> result = [];
    for (var booking in bookings) {
      if (booking.venueId == venueId) {
        result.add(booking);
      }
    }
    return result;
  }

  // A date is taken once a booking for it is accepted, paid or done.
  bool isDateBooked(String venueId, DateTime date) {
    // The taken dates the server sent with the venue
    for (var takenDate in venueById(venueId).bookedDates) {
      if (AppFormat.isSameDay(takenDate, date)) {
        return true;
      }
    }

    // Our own bookings (they can be newer than the venue list)
    for (var booking in bookings) {
      final bool sameVenue = booking.venueId == venueId;
      final bool sameDay = AppFormat.isSameDay(booking.eventDate, date);
      final bool takesTheDate = booking.status == 'Accepted' ||
          booking.status == 'Confirmed' ||
          booking.status == 'Completed';
      if (sameVenue && sameDay && takesTheDate) {
        return true;
      }
    }
    return false;
  }

  // ════════════════ BOOKING ACTIONS (both sides) ════════════════

  // Puts the server's newest copy of a booking in the list
  void putBooking(Map<String, dynamic> json) {
    final BookingModel fresh = BookingModel.fromJson(json);
    for (int i = 0; i < bookings.length; i++) {
      if (bookings[i].serverId == fresh.serverId) {
        bookings[i] = fresh;
        return;
      }
    }
    bookings.insert(0, fresh);
  }

  // Sends one booking action to the server.
  // true = done. false = the server said no (its message is shown).
  Future<bool> bookingAction(String url, Map<String, dynamic> body) async {
    var response = await api.post(url: url, body: body, isToken: true);
    var json = ApiController.readJson(response.$2);

    if (response.$1 == 200 || response.$1 == 201) {
      putBooking(json['booking']);
      refreshAll(); // other bookings and notifications may have changed too
      return true;
    }

    Get.snackbar('Not done', '${json['message']}');
    return false;
  }

  // Customer: sends a new request. Returns the new booking number, or null.
  Future<String?> sendRequest({
    required VenueModel venue,
    required String eventType,
    required DateTime date,
    required int guests,
    required int amount,
  }) async {
    var response = await api.post(
      url: ApiConstants.bookingsApi,
      isToken: true,
      body: {
        'venueId': venue.id,
        'eventType': eventType,
        'eventDate': apiDate(date),
        'guests': guests,
        'amount': amount,
      },
    );
    var json = ApiController.readJson(response.$2);

    if (response.$1 == 201) {
      putBooking(json['booking']);
      refreshAll();
      return json['booking']['code'];
    }

    Get.snackbar('Request not sent', '${json['message']}');
    return null;
  }

  // Either side: sends a new price.
  Future<bool> sendOffer(BookingModel booking, int amount, bool byManager) async {
    return bookingAction(
      '${ApiConstants.bookingsApi}/${booking.serverId}/offer',
      {'amount': amount},
    );
  }

  // Either side: accepts the other side's latest price.
  Future<bool> acceptOffer(BookingModel booking, bool byManager) async {
    return bookingAction('${ApiConstants.bookingsApi}/${booking.serverId}/accept', {});
  }

  // Manager: says no to a request.
  Future<bool> declineRequest(BookingModel booking) async {
    return bookingAction('${ApiConstants.bookingsApi}/${booking.serverId}/decline', {});
  }

  // Customer: pays the 25% advance.
  Future<bool> payAdvance(BookingModel booking, String method) async {
    return bookingAction(
      '${ApiConstants.bookingsApi}/${booking.serverId}/pay',
      {'paymentMethod': method},
    );
  }

  // Customer: writes a review after the event.
  Future<bool> addReview(BookingModel booking, int rating, String text) async {
    return bookingAction(
      '${ApiConstants.bookingsApi}/${booking.serverId}/review',
      {'rating': rating, 'text': text},
    );
  }

  // ════════════════ MANAGER DASHBOARD MATHS ════════════════
  // (The server does the same maths in GET /api/manager/dashboard)

  int countByStatus(String venueId, String status) {
    int count = 0;
    for (var booking in bookingsOfVenue(venueId)) {
      if (booking.status == status) {
        count = count + 1;
      }
    }
    return count;
  }

  // Advances paid through the app (Confirmed + Completed bookings)
  int advancesReceived(String venueId) {
    int total = 0;
    for (var booking in bookingsOfVenue(venueId)) {
      if (booking.status == 'Confirmed' || booking.status == 'Completed') {
        total = total + booking.advance();
      }
    }
    return total;
  }

  // Balances the customers will pay at the venue (Confirmed bookings)
  int balanceToCollect(String venueId) {
    int total = 0;
    for (var booking in bookingsOfVenue(venueId)) {
      if (booking.status == 'Confirmed') {
        total = total + booking.balance();
      }
    }
    return total;
  }

  // ════════════════ VENUE (manager) ════════════════

  // Puts the server's newest copy of a venue in the list
  void putVenue(Map<String, dynamic> json) {
    final VenueModel fresh = VenueModel.fromJson(json);
    for (int i = 0; i < venues.length; i++) {
      if (venues[i].id == fresh.id) {
        venues[i] = fresh;
        return;
      }
    }
    venues.add(fresh);
  }

  // Checks the server's answer to a venue change
  bool venueAnswer((int, String) response) {
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200 || response.$1 == 201) {
      putVenue(json['venue']);
      return true;
    }
    Get.snackbar('Not saved', '${json['message']}');
    return false;
  }

  // The "Venue details" form
  Future<bool> saveVenue({
    required String name,
    required String area,
    required String address,
    required int rent,
    required int minGuests,
    required int maxGuests,
    required String about,
    required List<String> features,
  }) async {
    var response = await api.put(
      url: ApiConstants.managerVenueApi,
      isToken: true,
      body: {
        'name': name,
        'area': area,
        'address': address,
        'rent': rent,
        'minGuests': minGuests,
        'maxGuests': maxGuests,
        'about': about,
        'features': features,
      },
    );
    return venueAnswer(response);
  }

  // Uploads photos/videos picked on the phone
  Future<bool> uploadMedia(List<String> filePaths) async {
    var response = await api.upload(
      url: ApiConstants.managerMediaApi,
      fieldName: 'files',
      filePaths: filePaths,
    );
    return venueAnswer(response);
  }

  Future<bool> setCover(MediaModel item) async {
    var response = await api.patch(
      url: '${ApiConstants.managerMediaApi}/${item.id}/cover',
      isToken: true,
    );
    return venueAnswer(response);
  }

  Future<bool> deleteMedia(MediaModel item) async {
    var response = await api.delete(
      url: '${ApiConstants.managerMediaApi}/${item.id}',
      isToken: true,
    );
    return venueAnswer(response);
  }

  // ════════════════ CHAT (both sides) ════════════════

  // The server only sends the logged-in customer's own chats
  List<ChatModel> chatsOfCustomer(String customerName) {
    return List<ChatModel>.from(chats);
  }

  List<ChatModel> chatsOfVenue(String venueId) {
    List<ChatModel> result = [];
    for (var chat in chats) {
      if (chat.venueId == venueId) {
        result.add(chat);
      }
    }
    return result;
  }

  // Puts the server's newest copy of a chat at the top of the list
  void putChat(Map<String, dynamic> json) {
    final ChatModel fresh = ChatModel.fromJson(json);
    chats.removeWhere((chat) => chat.id == fresh.id);
    chats.insert(0, fresh);
  }

  // Finds the chat between this customer and this venue.
  // If they never talked, the server makes a new empty chat.
  Future<ChatModel?> chatFor(BookingModel booking) async {
    var response = await api.post(
      url: ApiConstants.chatsApi,
      isToken: true,
      body: {'bookingId': booking.serverId},
    );
    var json = ApiController.readJson(response.$2);

    if (response.$1 == 200) {
      putChat(json['chat']);
      return chatById(json['chat']['id']);
    }

    Get.snackbar('Chat', '${json['message']}');
    return null;
  }

  Future<void> sendMessage(ChatModel chat, String text, bool byManager) async {
    var response = await api.post(
      url: '${ApiConstants.chatsApi}/${chat.id}/messages',
      isToken: true,
      body: {'text': text},
    );
    var json = ApiController.readJson(response.$2);

    if (response.$1 == 201) {
      putChat(json['chat']);
    } else {
      Get.snackbar('Message not sent', '${json['message']}');
    }
  }

  // The chat is opened: its unread number goes back to 0
  void markChatRead(ChatModel chat, bool byManager) {
    if (byManager) {
      chat.unreadForManager = 0;
    } else {
      chat.unreadForCustomer = 0;
    }
    chats.refresh();
    api.patch(url: '${ApiConstants.chatsApi}/${chat.id}/read', isToken: true);
  }

  // ════════════════ NOTIFICATIONS (both sides) ════════════════

  // The server sends only the logged-in person's notifications,
  // so every notification in the list is ours.
  List<NotificationModel> notificationsFor(bool forManager, String key) {
    return notifications.toList();
  }

  int unreadCount(bool forManager, String key) {
    int count = 0;
    for (var item in notifications) {
      if (item.isUnread) {
        count = count + 1;
      }
    }
    return count;
  }

  void markRead(NotificationModel item) {
    item.isUnread = false;
    notifications.refresh();
    api.patch(url: '${ApiConstants.notificationsApi}/${item.id}/read', isToken: true);
  }

  void markAllRead(bool forManager, String key) {
    for (var item in notifications) {
      item.isUnread = false;
    }
    notifications.refresh();
    api.patch(url: '${ApiConstants.notificationsApi}/read-all', isToken: true);
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    super.onClose();
  }
}
