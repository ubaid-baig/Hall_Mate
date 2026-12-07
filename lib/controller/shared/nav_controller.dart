import 'package:get/get.dart';
import 'package:hall_mate/controller/user/booking/bookings_controller.dart';
import 'package:hall_mate/controller/user/chat/chat_controller.dart';
import 'package:hall_mate/controller/user/home/home_controller.dart';
import 'package:hall_mate/controller/user/venue/venue_search_controller.dart';

class NavController extends GetxController {
  RxInt currentIndex = 0.obs;

  // A tap on the bottom bar
  void changeIndex(int index) {
    currentIndex.value = index;

    // Tab dobara khula -> us ka taaza data API se lao.
    // isRegistered: controller pehle se bana ho tabhi (pehli baar onInit khud load karta hai)
    if (index == 0 && Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().loadUnreadCount();
    }
    // Search from the bottom bar starts fresh: no old words, all venues
    if (index == 1 && Get.isRegistered<VenueSearchController>()) {
      Get.find<VenueSearchController>().clearSearch();
    }
    if (index == 2 && Get.isRegistered<BookingsController>()) {
      Get.find<BookingsController>().loadBookings(reset: true);
    }
    if (index == 3 && Get.isRegistered<ChatController>()) {
      Get.find<ChatController>().loadChats(reset: true);
    }
  }

  // Opens a tab without the refresh above.
  // Used by the Home search field and the Filters sheet, which have
  // already given the Search tab its words or filters.
  void showTab(int index) {
    currentIndex.value = index;
  }
}