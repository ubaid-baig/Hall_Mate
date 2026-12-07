import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/controller/shared/nav_controller.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/user/booking/booking_confirmed_screen.dart';
import 'package:hall_mate/view/user/booking/booking_detail_screen.dart';
import 'package:hall_mate/view/user/booking/payment_screen.dart';
import 'package:hall_mate/view/user/booking/write_review_screen.dart';

class BookingsController extends GetxController {
  final ApiController api = ApiController();

  // The chips. Each one (except All) is a status.
  // The manager's Requests screen uses the same list.
  List<String> filters = [
    'All',
    'Requested',
    'Negotiating',
    'Accepted',
    'Confirmed',
    'Completed',
  ];

  RxInt selectedFilterIndex = 0.obs;

  RxList<BookingModel> bookings = <BookingModel>[].obs;
  RxBool isLoading = false.obs;

  // Chips ke number server bhejta hai: {All: 4, Requested: 1, ...}
  RxMap<String, int> counts = <String, int>{}.obs;

  // Page by page (weather app jaisa)
  int page = 1;
  bool hasNext = true;
  int callNumber = 0; // har API call ka number (purane jawab pehchanne ke liye)
  ScrollController scrollController = ScrollController();

  @override
  void onInit() {
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      if (scrollController.position.extentAfter < 150 && hasNext) {
        loadBookings();
      }
    });
    loadBookings(reset: true);
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // Chip tap -> usi status ki bookings API se (page 1 se)
  void selectFilter(int index) {
    selectedFilterIndex.value = index;
    loadBookings(reset: true);
  }

  // GET /api/bookings?status=Requested&page=1&limit=10
  Future<void> loadBookings({bool reset = false}) async {
    if (reset) {
      bookings.clear();
      page = 1;
      hasNext = true;
      isLoading.value = false; // naya filter: purani request ka intezar nahi
    }
    if (isLoading.value || !hasNext) return;

    Map<String, String> queryParams = {'page': '$page', 'limit': '10'};
    if (selectedFilterIndex.value != 0) {
      queryParams.addAll({'status': filters[selectedFilterIndex.value]});
    }

    isLoading.value = true;
    callNumber = callNumber + 1;
    final int myCall = callNumber;
    var response = await api.get(
      url: ApiConstants.bookingsApi,
      isToken: true,
      queryParams: queryParams,
    );
    if (myCall != callNumber) return; // beech mein naya filter aa gaya, yeh purana jawab hai
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      for (var item in json['bookings']) {
        bookings.add(BookingModel.fromJson(item));
      }
      // counts ek Map hai: har key ka number int mein
      Map<String, int> newCounts = {};
      json['counts'].forEach((key, value) {
        newCounts[key] = value;
      });
      counts.assignAll(newCounts);

      hasNext = json['meta']['hasNext'];
      page++;
    }
    isLoading.value = false;
  }

  // The numbers of all the chips at once (server ke counts se)
  List<String> allCounts() {
    List<String> result = [];
    for (var status in filters) {
      result.add('${counts[status] ?? 0}');
    }
    return result;
  }

  // ── What one booking card says ──

  MediaModel photoOf(BookingModel booking) {
    return booking.venueCover();
  }

  // "Sat 19 Dec 2026 · Walima · 300 guests"
  String detailsText(BookingModel booking) {
    return '${AppFormat.dateWithYear(booking.eventDate)} · '
        '${booking.eventType} · ${booking.guests} guests';
  }

  String infoText(BookingModel booking) {
    final String latest = AppFormat.rupees(booking.latestOffer().amount);
    if (booking.status == 'Requested') {
      return 'Waiting for the venue · you offered $latest';
    } else if (booking.isCustomerTurn()) {
      return 'New counter: $latest';
    } else if (booking.status == 'Negotiating') {
      return 'You offered $latest · waiting for reply';
    } else if (booking.status == 'Accepted') {
      return 'Pay the ${AppFormat.rupees(booking.advance())} advance to confirm';
    } else if (booking.status == 'Confirmed') {
      return 'Advance paid · ${AppFormat.rupees(booking.advance())}';
    } else if (booking.status == 'Completed') {
      return booking.isReviewed ? 'You reviewed this venue' : 'How was your event?';
    }
    return 'The venue declined this request';
  }

  String buttonText(BookingModel booking) {
    if (booking.isCustomerTurn()) {
      return 'Reply';
    } else if (booking.status == 'Accepted') {
      return 'Pay advance';
    } else if (booking.status == 'Confirmed') {
      return 'Receipt';
    } else if (booking.status == 'Completed' && !booking.isReviewed) {
      return 'Write a review';
    }
    return 'View';
  }

  // The button is green when the customer has something to do
  bool isButtonFilled(BookingModel booking) {
    return booking.isCustomerTurn() ||
        booking.status == 'Accepted' ||
        (booking.status == 'Completed' && !booking.isReviewed);
  }

  // Sahi screen kholo. Wapas aane par list taaza (status badal gaya ho sakta hai).
  Future<void> openBooking(BookingModel booking) async {
    if (booking.status == 'Accepted') {
      await Get.to(() => PaymentScreen(bookingId: booking.id));
    } else if (booking.status == 'Confirmed') {
      await Get.to(() => BookingConfirmedScreen(bookingId: booking.id));
    } else if (booking.status == 'Completed' && !booking.isReviewed) {
      await Get.to(() => WriteReviewScreen(bookingId: booking.id));
    } else {
      await Get.to(() => BookingDetailScreen(bookingId: booking.id));
    }
    loadBookings(reset: true);
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    scrollController.dispose();
    super.onClose();
  }

  Timer? refreshTimer;
  bool isRefreshing = false;

  Future<void> refreshLiveData() async {
    if (isRefreshing || isLoading.value) return;
    if (!Get.isRegistered<NavController>()) return;
    if (Get.find<NavController>().currentIndex.value != 2) return;
    isRefreshing = true;
    final int myCall = callNumber;
    final int size = bookings.length > 50 ? 50 : (bookings.length > 10 ? bookings.length : 10);
    Map<String, String> queryParams = {'page': '1', 'limit': '$size'};
    if (selectedFilterIndex.value != 0) {
      queryParams.addAll({'status': filters[selectedFilterIndex.value]});
    }
    var response = await api.get(
      url: ApiConstants.bookingsApi,
      isToken: true,
      queryParams: queryParams,
    );
    isRefreshing = false;
    if (isLoading.value || myCall != callNumber) return;
    if (response.$1 != 200) return;

    var json = ApiController.readJson(response.$2);
    List<BookingModel> fresh = [];
    for (var item in json['bookings']) {
      fresh.add(BookingModel.fromJson(item));
    }
    if (size == 50 && bookings.length > 50) {
      fresh.addAll(bookings.sublist(50));
    }
    bookings.assignAll(fresh);
    Map<String, int> newCounts = {};
    json['counts'].forEach((key, value) {
      newCounts[key] = value;
    });
    counts.assignAll(newCounts);
  }
}
