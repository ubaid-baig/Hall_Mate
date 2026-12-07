import 'dart:async';

import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/manager/chat/manager_chat_room_screen.dart';

// Request detail (manager side). It has the same functions as the
// customer's BookingDetailController, seen from the venue's side.
class RequestDetailController extends GetxController {
  final ApiController api = ApiController();
  final String bookingId;

  RequestDetailController(this.bookingId);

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
      Get.snackbar('Request', '${json['message']}');
    }
    isLoading.value = false;
  }

  // Counter offer sheet ki nayi booking
  void showBooking(BookingModel updated) {
    booking.value = updated;
  }

  // accept / decline dono isi se: POST, phir server ki booking screen par
  Future<bool> bookingAction(String action) async {
    if (isBusy.value) return false;

    isBusy.value = true;
    var response = await api.post(
      url: '${ApiConstants.bookingsApi}/$bookingId/$action',
      isToken: true,
    );
    isBusy.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      booking.value = BookingModel.fromJson(json['booking']);
      return true;
    }
    Get.snackbar('Not done', '${json['message']}');
    return false;
  }

  List<String> steps = [
    'Requested',
    'Negotiating',
    'Accepted',
    'Confirmed',
    'Completed',
  ];

  // ── One offer card ──

  String offerSender(BookingModel booking, OfferModel offer) {
    if (offer.byManager) {
      return 'You';
    }
    return booking.customerName;
  }

  // "17% below the listed rent · Mon 16 Nov, 9:14 pm"
  String offerNote(BookingModel booking, OfferModel offer) {
    return '${BookingModel.compareWithListed(offer.amount, booking.listedRent)}'
        ' · ${AppFormat.dateAndTime(offer.sentAt)}';
  }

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
    if (booking.isManagerTurn()) {
      return '${booking.customerName} sent an offer. It is your turn to reply.';
    } else if (booking.isOpen()) {
      return 'Waiting for ${booking.customerName} to reply.';
    } else if (booking.status == 'Accepted') {
      return 'Agreed at ${AppFormat.rupees(booking.agreedAmount())}. '
          'Waiting for the ${AppFormat.rupees(booking.advance())} advance.';
    } else if (booking.status == 'Confirmed') {
      return 'Advance ${AppFormat.rupees(booking.advance())} received. '
          '${AppFormat.rupees(booking.balance())} to collect at the venue.';
    } else if (booking.status == 'Completed') {
      return booking.isReviewed
          ? 'Event done. ${booking.customerName} left a review.'
          : 'Event done.';
    }
    return 'You declined this request.';
  }

  // "Accept · Rs 2,55,000"
  String acceptText(BookingModel booking) {
    return 'Accept · ${AppFormat.rupees(booking.latestOffer().amount)}';
  }

  // The customer's price is accepted. The customer can now pay the advance.
  // POST /api/bookings/:id/accept
  Future<void> accept(BookingModel booking) async {
    final bool isDone = await bookingAction('accept');
    if (isDone) {
      Get.snackbar(
        'Offer accepted',
        '${booking.customerName} can now pay the advance',
      );
    }
  }

  // POST /api/bookings/:id/decline
  Future<void> decline(BookingModel booking) async {
    final bool isDone = await bookingAction('decline');
    if (isDone) {
      Get.snackbar('Request declined', '${booking.customerName} has been told');
    }
  }

  // POST /api/chats {bookingId} -> is booking ki chat
  Future<void> openChat(BookingModel booking) async {
    var response = await api.post(
      url: ApiConstants.chatsApi,
      isToken: true,
      body: {'bookingId': booking.id},
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200 || response.$1 == 201) {
      final ChatModel chat = ChatModel.fromJson(json['chat']);
      Get.to(() => ManagerChatRoomScreen(chatId: chat.id));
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
