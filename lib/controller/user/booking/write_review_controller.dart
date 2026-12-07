import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/utils/app_format.dart';

class WriteReviewController extends GetxController {
  final ApiController api = ApiController();
  final String bookingId;

  WriteReviewController(this.bookingId);

  Rx<BookingModel> booking = BookingModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    loadBooking();
    super.onInit();
  }

  // GET /api/bookings/:id -> venue ka naam, event ki date
  Future<void> loadBooking() async {
    isLoading.value = true;
    var response = await api.get(
      url: '${ApiConstants.bookingsApi}/$bookingId',
      isToken: true,
    );
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      booking.value = BookingModel.fromJson(json['booking']);
    }
    isLoading.value = false;
  }

  // "Walima · Sat 19 Dec 2026 · 300 guests"
  String eventLine(BookingModel booking) {
    return '${booking.eventType} · ${AppFormat.dateWithYear(booking.eventDate)}'
        ' · ${booking.guests} guests';
  }

  // ── Stars ──
  RxInt overallRating = 5.obs;

  List<String> ratingLabels = ['Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  void setOverallRating(int stars) {
    overallRating.value = stars;
  }

  String ratingLabel() {
    return ratingLabels[overallRating.value - 1];
  }

  // ── Review text ──
  TextEditingController reviewController = TextEditingController();

  // How many letters are typed. .obs because the "84 / 500" text watches it.
  RxInt letterCount = 0.obs;

  void updateLetterCount(String text) {
    letterCount.value = text.length;
  }

  String counterText() {
    return '${letterCount.value} / 500';
  }

  // The review is added to the venue, so every customer sees it
  // on Venue detail, and the manager gets a "New review" notification.
  RxBool isPosting = false.obs;

  Future<void> postReview(BookingModel booking) async {
    final String text = reviewController.text.trim();
    if (text.isEmpty) {
      Get.snackbar('Review missing', 'Please write a few words');
      return;
    }
    if (text.length > 500) {
      Get.snackbar('Too long', 'Please keep it under 500 letters');
      return;
    }
    if (isPosting.value) {
      return;
    }

    // POST /api/bookings/:id/review {rating, text}
    isPosting.value = true;
    var response = await api.post(
      url: '${ApiConstants.bookingsApi}/${booking.id}/review',
      isToken: true,
      body: {'rating': overallRating.value, 'text': text},
    );
    isPosting.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      Get.back();
      Get.snackbar('Thank you!', 'Your review has been posted');
    } else {
      Get.snackbar('Review', '${json['message']}');
    }
  }

  @override
  void onClose() {
    reviewController.dispose();
    super.onClose();
  }
}
