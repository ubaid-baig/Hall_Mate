import 'package:get/get.dart';
import 'package:hall_mate/controller/manager/dashboard_controller.dart';
import 'package:hall_mate/controller/manager/manager_chat_controller.dart';
import 'package:hall_mate/controller/manager/requests_controller.dart';

// Remembers which bottom tab of the manager app is selected.
// 0 = Dashboard, 1 = Requests, 2 = My venue, 3 = Chat, 4 = Profile
// (the same idea as NavController on the customer side)
class ManagerNavController extends GetxController {
  RxInt currentIndex = 0.obs;

  void changeIndex(int index) {
    currentIndex.value = index;

    // Tab dobara khula -> taaza data API se
    if (index == 0 && Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadDashboard();
    }
    if (index == 1 && Get.isRegistered<RequestsController>()) {
      Get.find<RequestsController>().loadBookings(reset: true);
    }
    if (index == 3 && Get.isRegistered<ManagerChatController>()) {
      Get.find<ManagerChatController>().loadChats(reset: true);
    }
  }
}
