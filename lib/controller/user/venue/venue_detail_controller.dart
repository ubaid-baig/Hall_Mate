import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/user/booking/booking_request_screen.dart';
import 'package:hall_mate/view/user/venue/venue_map_screen.dart';

class VenueDetailController extends GetxController {
  final ApiController api = ApiController();
  final String venueId;

  VenueDetailController(this.venueId);

  // Jab tak API se nahi aata, khaali venue (screen crash na ho)
  Rx<VenueModel> venue = VenueModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    makeNextDays();
    loadVenue();
    super.onInit();
  }

  // GET /api/venues/:id -> photos, reviews, booked dates sab
  Future<void> loadVenue() async {
    isLoading.value = true;
    var response = await api.get(
      url: '${ApiConstants.venuesApi}/$venueId',
      isToken: true,
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      venue.value = VenueModel.fromJson(json['venue']);
    } else {
      Get.snackbar('Venue', '${json['message']}');
    }
    isLoading.value = false;
  }

  // ── Free dates: the next 14 days, starting today ──
  // 0 = today, 1 = tomorrow ... 13 = the 14th day
  List<int> dayNumbers = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13];
  List<DateTime> nextDays = [];

  // Made once when the screen opens, not on every build
  void makeNextDays() {
    for (int number in dayNumbers) {
      nextDays.add(AppFormat.today().add(Duration(days: number)));
    }
  }

  // The day the customer picked: today at first.
  // It can be a strip day, or any day from "Pick another date".
  Rx<DateTime> selectedDate = AppFormat.today().obs;

  void selectDate(DateTime day) {
    selectedDate.value = day;
  }

  // true for the strip day that is picked (it turns green)
  bool isSelected(DateTime day) {
    return AppFormat.isSameDay(day, selectedDate.value);
  }

  // Server ne venue ke saath saari aane wali booked dates bheji hain
  bool isFree(VenueModel venue, DateTime date) {
    for (var takenDate in venue.bookedDates) {
      if (AppFormat.isSameDay(takenDate, date)) {
        return false;
      }
    }
    return true;
  }

  bool isSelectedFree(VenueModel venue) {
    return isFree(venue, selectedDate.value);
  }

  // "Sat 19 Dec 2026" (the year too, because a picked date can be far away)
  String selectedDateText() {
    return AppFormat.dateWithYear(selectedDate.value);
  }

  // "Request booking": only for a free day
  void requestBooking(VenueModel venue) {
    if (!isSelectedFree(venue)) {
      Get.snackbar(
        'Date booked',
        '${selectedDateText()} is already booked. Please pick another date.',
      );
      return;
    }
    // The picked day is sent along, so the request starts on that date
    Get.to(
          () => BookingRequestScreen(
        venueId: venue.id,
        startDate: selectedDate.value,
      ),
    );
  }

  // ── Feature tiles: capacity first, then up to 2 of the venue's features ──
  List<Map<String, String>> featureTiles(VenueModel venue) {
    List<Map<String, String>> tiles = [
      {'icon': 'guests', 'label': 'Up to ${venue.maxGuests} guests'},
    ];
    for (var feature in venue.features) {
      if (tiles.length < 3) {
        tiles.add({'icon': feature, 'label': feature});
      }
    }
    return tiles;
  }

  // Next to the stars: "(3 reviews)". The screen shows it only when there
  // are reviews, because the stars already say "New".
  String reviewsText(VenueModel venue) {
    if (venue.reviews.length == 1) {
      return '(1 review)';
    }
    return '(${venue.reviews.length} reviews)';
  }

  // The heading: "Reviews (3)", or just "Reviews"
  String reviewsTitle(VenueModel venue) {
    if (venue.reviews.isEmpty) {
      return 'Reviews';
    }
    return 'Reviews (${venue.reviews.length})';
  }

  void openMap(VenueModel venue) {
    if (!venue.hasLocation()) return;
    Get.to(
      () => VenueMapScreen(
        venueId: venue.id,
        venueName: venue.name,
        addressText: venue.address.isEmpty ? '${venue.area}, Karachi' : venue.address,
        latitude: venue.latitude!,
        longitude: venue.longitude!,
      ),
    );
  }
}