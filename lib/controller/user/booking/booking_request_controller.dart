import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/model/booking_request_model.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/user/booking/booking_detail_screen.dart';

class BookingRequestController extends GetxController {
  final ApiController api = ApiController();

  final String venueId;
  final DateTime startDate;

  // Venue detail se venue ki id aur chuna hua din aata hai
  BookingRequestController({required this.venueId, required this.startDate});

  Rx<VenueModel> venue = VenueModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    eventDate.value = startDate;
    loadVenue();
    super.onInit();
  }

  // GET /api/venues/:id -> rent, guests ki had, booked dates
  Future<void> loadVenue() async {
    isLoading.value = true;
    var response = await api.get(
      url: '${ApiConstants.venuesApi}/$venueId',
      isToken: true,
    );
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      venue.value = VenueModel.fromJson(json['venue']);

      // Fields shuru mein: kam se kam guests aur venue ka rent
      guests.value = venue.value.minGuests;
      offer.value = venue.value.rent;
      priceController.text = '${venue.value.rent}';
    }
    isLoading.value = false;
  }

  // ── Event date ──
  Rx<DateTime> eventDate = DateTime.now().obs;

  // "Saturday, 19 December 2026"
  String eventDateText() {
    return AppFormat.fullDate(eventDate.value);
  }

  // Server ki bheji hui booked dates mein yeh din hai?
  bool isDateFree() {
    for (var takenDate in venue.value.bookedDates) {
      if (AppFormat.isSameDay(takenDate, eventDate.value)) {
        return false;
      }
    }
    return true;
  }

  void changeDate(DateTime newDate) {
    for (var takenDate in venue.value.bookedDates) {
      if (AppFormat.isSameDay(takenDate, newDate)) {
        Get.snackbar(
          'Date not available',
          '${venue.value.name} is already booked on ${AppFormat.shortDate(newDate)}',
        );
        return;
      }
    }
    eventDate.value = newDate;
  }

  // ── Event type ──
  List<String> eventTypes = ['Walima', 'Barat', 'Mehndi', 'Birthday', 'Corporate'];

  RxInt selectedEventIndex = (-1).obs;

  void selectEvent(int index) {
    selectedEventIndex.value = index;
  }

  // ── Guests ──
  RxInt guests = 0.obs;

  // "Hall fits 150 – 500"
  String guestsHint() {
    return 'Hall fits ${venue.value.minGuests} – ${venue.value.maxGuests}';
  }

  // The - button: 50 fewer, but never below the minimum
  void removeGuests() {
    final int min = venue.value.minGuests;
    if (guests.value <= min) return;
    guests.value = guests.value - 50 < min ? min : guests.value - 50;
  }

  // The + button: 50 more, but never above the maximum
  void addGuests() {
    final int max = venue.value.maxGuests;
    if (guests.value >= max) return;
    guests.value = guests.value + 50 > max ? max : guests.value + 50;
  }

  // ── Your offer (the total rent you want to pay) ──
  TextEditingController priceController = TextEditingController();

  RxInt offer = 0.obs;

  void updateOffer(String text) {
    offer.value = int.tryParse(text.replaceAll(',', '')) ?? 0;
  }

  // "17% below the listed rent"
  String compareText() {
    return BookingModel.compareWithListed(offer.value, venue.value.rent);
  }

  // 25% of the offer
  int advance() {
    return BookingModel.advanceOf(offer.value);
  }

  String noteText =
      'The manager can accept, decline or counter your offer. '
      'You will get a notification when they reply.';

  RxBool isSending = false.obs;

  // POST /api/bookings
  Future<void> sendRequest() async {
    if (selectedEventIndex.value == -1) {
      Get.snackbar('Event', 'Please pick the event');
      return;
    }
    if (offer.value <= 0) {
      Get.snackbar('Price missing', 'Please enter your offer');
      return;
    }
    if (!isDateFree()) {
      Get.snackbar('Date not available', 'Please pick another date');
      return;
    }
    if (isSending.value) {
      return; // pehle se ja raha hai, doosra tap kuch nahi karega
    }

    // 1) Model banao  2) toJson() se Map  3) ApiController jsonEncode karke bhejega
    BookingRequestModel request = BookingRequestModel(
      venueId: venueId,
      eventType: eventTypes[selectedEventIndex.value],
      eventDate: AppFormat.apiDate(eventDate.value),
      guests: guests.value,
      amount: offer.value,
    );

    isSending.value = true;
    var response = await api.post(
      url: ApiConstants.bookingsApi,
      isToken: true,
      body: request.toJson(),
    );
    isSending.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 201) {
      // Server ne nayi booking wapas bheji -> uski id se detail screen
      final BookingModel booking = BookingModel.fromJson(json['booking']);
      Get.off(() => BookingDetailScreen(bookingId: booking.id));
      Get.snackbar('Request sent', 'You will get a notification when the manager replies');
    } else {
      Get.snackbar('Request not sent', '${json['message']}');
    }
  }

  @override
  void onClose() {
    priceController.dispose();
    super.onClose();
  }
}
