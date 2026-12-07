import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/manager/requests/request_detail_screen.dart';

// The manager's Requests tab. Customer ki My Bookings jaisa,
// bas server isi manager ke venue ki bookings bhejta hai.
class RequestsController extends GetxController {
  final ApiController api = ApiController();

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
  RxMap<String, int> counts = <String, int>{}.obs; // chips ke number (server se)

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

  // Chip tap -> us status ki requests API se
  void selectFilter(int index) {
    selectedFilterIndex.value = index;
    loadBookings(reset: true);
  }

  // GET /api/bookings?status=...&page=1&limit=10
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

  List<String> allCounts() {
    List<String> result = [];
    for (var status in filters) {
      result.add('${counts[status] ?? 0}');
    }
    return result;
  }

  String detailsText(BookingModel booking) {
    return '${AppFormat.dateWithYear(booking.eventDate)} · '
        '${booking.eventType} · ${booking.guests} guests';
  }

  String infoText(BookingModel booking) {
    final String latest = AppFormat.rupees(booking.latestOffer().amount);
    if (booking.status == 'Requested') {
      return 'Offered $latest · listed ${AppFormat.rupees(booking.listedRent)}';
    } else if (booking.isManagerTurn()) {
      return 'New counter: $latest';
    } else if (booking.status == 'Negotiating') {
      return 'You offered $latest · waiting for reply';
    } else if (booking.status == 'Accepted') {
      return 'Waiting for the ${AppFormat.rupees(booking.advance())} advance';
    } else if (booking.status == 'Confirmed') {
      return 'Advance received · ${AppFormat.rupees(booking.advance())}';
    } else if (booking.status == 'Completed') {
      return 'Event done · ${AppFormat.rupees(booking.agreedAmount())}';
    }
    return 'You declined this request';
  }

  String buttonText(BookingModel booking) {
    if (booking.isManagerTurn()) {
      return 'Reply';
    }
    return 'View';
  }

  // Green when the manager has to answer
  bool isButtonFilled(BookingModel booking) {
    return booking.isManagerTurn();
  }

  // Request kholo. Wapas aane par list taaza.
  Future<void> openRequest(BookingModel booking) async {
    await Get.to(() => RequestDetailScreen(bookingId: booking.id));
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
    if (!Get.isRegistered<ManagerNavController>()) return;
    if (Get.find<ManagerNavController>().currentIndex.value != 1) return;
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
