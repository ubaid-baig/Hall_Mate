import 'dart:async';

import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/user/booking/payment_screen.dart';
import 'package:hall_mate/view/user/chat/chat_room_screen.dart';

// Booking detail (customer side). The manager's Request detail
// has a controller with the same functions, seen from the venue's side.
class BookingDetailController extends GetxController {
  final ApiController api = ApiController();
  final String bookingId;

  BookingDetailController(this.bookingId);

  Rx<BookingModel> booking = BookingModel.empty('').obs;
  RxBool isLoading = true.obs;
  RxBool isBusy = false.obs; // koi button ka kaam chal raha hai

  @override
  void onInit() {
    loadBooking();
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // GET /api/bookings/:id
  Future<void> loadBooking() async {
    isLoading.value = true;
    var response = await api.get(
      url: '${ApiConstants.bookingsApi}/$bookingId',
      isToken: true,
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      booking.value = BookingModel.fromJson(json['booking']);
    } else {
      Get.snackbar('Booking', '${json['message']}');
    }
    isLoading.value = false;
  }

  // Counter offer sheet naya booking wapas deti hai -> screen par dikhao
  void showBooking(BookingModel updated) {
    booking.value = updated;
  }

  List<String> steps = [
    'Requested',
    'Negotiating',
    'Accepted',
    'Confirmed',
    'Completed',
  ];

  // ── One offer card ──

  // Who sent it: 'You' or the venue
  String offerSender(BookingModel booking, OfferModel offer) {
    if (offer.byManager) {
      return booking.venueName;
    }
    return 'You';
  }

  // "17% below the listed rent · Mon 16 Nov, 9:14 pm"
  String offerNote(BookingModel booking, OfferModel offer) {
    return '${BookingModel.compareWithListed(offer.amount, booking.listedRent)}'
        ' · ${AppFormat.dateAndTime(offer.sentAt)}';
  }

  // The pill on the card. Only the last offer is 'Latest' (or 'Accepted').
  String offerTag(BookingModel booking, int index) {
    final bool isLast = index == booking.offers.length - 1;
    if (!isLast) {
      return 'Countered';
    } else if (booking.status == 'Declined') {
      return 'Declined';
    } else if (booking.isOpen()) {
      return 'Latest';
    }
    return 'Accepted';
  }

  // ── The grey line above the bottom buttons ──
  String bottomNote(BookingModel booking) {
    if (booking.isCustomerTurn()) {
      return '${booking.venueName} sent a new offer. It is your turn to reply.';
    } else if (booking.isOpen()) {
      return 'Waiting for ${booking.venueName} to reply.';
    } else if (booking.status == 'Accepted') {
      return 'Offer accepted at ${AppFormat.rupees(booking.agreedAmount())}. '
          'Pay the 25% advance to confirm your date.';
    } else if (booking.status == 'Confirmed') {
      return 'Advance paid. ${AppFormat.rupees(booking.balance())} '
          'is paid at the venue.';
    } else if (booking.status == 'Completed') {
      return booking.isReviewed
          ? 'Thank you for your review.'
          : 'Your event is over. How was it?';
    }
    return '${booking.venueName} declined this request.';
  }

  // "Accept · Rs 2,80,000"
  String acceptText(BookingModel booking) {
    return 'Accept · ${AppFormat.rupees(booking.latestOffer().amount)}';
  }

  // POST /api/bookings/:id/accept -> phir payment screen
  Future<void> accept(BookingModel booking) async {
    if (isBusy.value) return;

    isBusy.value = true;
    var response = await api.post(
      url: '${ApiConstants.bookingsApi}/${booking.id}/accept',
      isToken: true,
    );
    isBusy.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      this.booking.value = BookingModel.fromJson(json['booking']);
      Get.snackbar('Offer accepted', 'Pay the advance to confirm your date');
      await Get.to(() => PaymentScreen(bookingId: booking.id));
      loadBooking(); // payment se wapas -> taaza status
    } else {
      Get.snackbar('Not done', '${json['message']}');
    }
  }

  // POST /api/chats {bookingId} -> server is booking ki chat deta hai (ya nayi banata hai)
  Future<void> openChat(BookingModel booking) async {
    var response = await api.post(
      url: ApiConstants.chatsApi,
      isToken: true,
      body: {'bookingId': booking.id},
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200 || response.$1 == 201) {
      final ChatModel chat = ChatModel.fromJson(json['chat']);
      Get.to(() => ChatRoomScreen(chatId: chat.id));
    } else {
      Get.snackbar('Chat', '${json['message']}');
    }
  }

  Timer? refreshTimer;
  bool isRefreshing = false;
  String lastBody = '';

  Future<void> refreshLiveData() async {
    if (isRefreshing || isLoading.value || isBusy.value) return;
    isRefreshing = true;
    var response = await api.get(
      url: '${ApiConstants.bookingsApi}/$bookingId',
      isToken: true,
    );
    isRefreshing = false;
    if (isBusy.value) return;
    if (response.$1 != 200 || response.$2 == lastBody) return;
    lastBody = response.$2;
    var json = ApiController.readJson(response.$2);
    booking.value = BookingModel.fromJson(json['booking']);
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    super.onClose();
  }
}
