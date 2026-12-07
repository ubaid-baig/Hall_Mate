import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/utils/app_format.dart';

// Used by the "Make a counter offer" sheet.
// The same sheet opens for the customer and for the manager,
// only "byManager" is different.
class CounterOfferController extends GetxController {
  final ApiController api = ApiController();

  TextEditingController priceController = TextEditingController();

  RxInt price = 0.obs;

  // Called every time the sheet opens:
  // the field starts with the other side's latest offer.
  void start(BookingModel booking) {
    price.value = booking.latestOffer().amount;
    priceController.text = '${price.value}';
  }

  void updatePrice(String text) {
    price.value = int.tryParse(text.replaceAll(',', '')) ?? 0;
  }

  // "Their latest offer: Rs 2,80,000"
  String theirOfferText(BookingModel booking) {
    return 'Their latest offer: ${AppFormat.rupees(booking.latestOffer().amount)}';
  }

  // "7% below the listed rent"
  String compareText(BookingModel booking) {
    return BookingModel.compareWithListed(price.value, booking.listedRent);
  }

  // "Advance once accepted: Rs 65,000"
  String advanceText() {
    return 'Advance once accepted: '
        '${AppFormat.rupees(BookingModel.advanceOf(price.value))}';
  }

  RxBool isSending = false.obs;

  // POST /api/bookings/:id/offer {amount}
  // Server ki nayi booking wapas karta hai (null = nahi gaya)
  Future<BookingModel?> send(BookingModel booking) async {
    if (price.value <= 0) {
      Get.snackbar('Price missing', 'Please enter your price');
      return null;
    }
    if (price.value == booking.latestOffer().amount) {
      Get.snackbar('Same price', 'To agree to this price, tap Accept instead');
      return null;
    }
    if (isSending.value) {
      return null;
    }

    isSending.value = true;
    var response = await api.post(
      url: '${ApiConstants.bookingsApi}/${booking.id}/offer',
      isToken: true,
      body: {'amount': price.value},
    );
    isSending.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      return BookingModel.fromJson(json['booking']);
    }
    Get.snackbar('Not sent', '${json['message']}');
    return null;
  }
}
