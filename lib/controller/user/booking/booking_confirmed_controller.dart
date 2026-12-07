import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';

// Booking confirmed (receipt) screen. Booking id se API se laati hai.
class BookingConfirmedController extends GetxController {
  final ApiController api = ApiController();
  final String bookingId;

  BookingConfirmedController(this.bookingId);

  Rx<BookingModel> booking = BookingModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    loadBooking();
    super.onInit();
  }

  // GET /api/bookings/:id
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
}
