import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/user/booking/booking_confirmed_screen.dart';

class PaymentController extends GetxController {
  final ApiController api = ApiController();
  final String bookingId;

  PaymentController(this.bookingId);

  Rx<BookingModel> booking = BookingModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    loadBooking();
    super.onInit();
  }

  // GET /api/bookings/:id -> advance, balance yahin se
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

  RxInt selectedMethodIndex = 0.obs;

  void selectMethod(int index) {
    selectedMethodIndex.value = index;
  }

  List<Map<String, String>> methods = [
    {
      'iconType': 'card',
      'title': 'Debit / credit card',
      'subtitle': 'Visa ending 4242',
    },
    {
      'iconType': 'wallet',
      'title': 'JazzCash',
      'subtitle': 'Mobile wallet',
    },
    {
      'iconType': 'wallet',
      'title': 'Easypaisa',
      'subtitle': 'Mobile wallet',
    },
    {
      'iconType': 'bank',
      'title': 'Bank transfer',
      'subtitle': 'Upload your receipt after paying',
    },
  ];

  // "Shaan Banquet Hall · Sat 19 Dec"
  String summaryLine(BookingModel booking) {
    return '${booking.venueName} · ${AppFormat.shortDate(booking.eventDate)}';
  }

  // POST /api/bookings/:id/pay {paymentMethod}
  // Booking dono taraf Confirmed, manager ko "Advance received" notification
  RxBool isPaying = false.obs;

  Future<void> pay(BookingModel booking) async {
    if (isPaying.value) {
      return;
    }
    final String method = methods[selectedMethodIndex.value]['title']!;

    isPaying.value = true;
    var response = await api.post(
      url: '${ApiConstants.bookingsApi}/${booking.id}/pay',
      isToken: true,
      body: {'paymentMethod': method},
    );
    isPaying.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      Get.off(() => BookingConfirmedScreen(bookingId: booking.id));
    } else {
      Get.snackbar('Payment', '${json['message']}');
    }
  }
}
