import 'dart:async';

import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/manager/dashboard/manager_notifications_screen.dart';
import 'package:hall_mate/view/manager/requests/request_detail_screen.dart';
import 'package:hall_mate/view/manager/venue/media_manager_screen.dart';

// The manager's home. Saare numbers server ginta hai
// (GET /api/manager/dashboard), app sirf dikhati hai.
class DashboardController extends GetxController {
  final ApiController api = ApiController();
  final AuthController auth = Get.find<AuthController>();

  Rx<VenueModel> venue = VenueModel.empty('').obs;
  RxList<BookingModel> waiting = <BookingModel>[].obs;
  RxBool isLoading = true.obs;

  // Server ke stats
  RxInt newRequests = 0.obs;
  RxInt negotiating = 0.obs;
  RxInt upcoming = 0.obs;
  RxInt advancesReceived = 0.obs;
  RxInt balanceToCollect = 0.obs;
  RxInt unreadCount = 0.obs;

  @override
  void onInit() {
    loadDashboard();
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // GET /api/manager/dashboard -> venue, stats, waitingForYou, unreadNotifications
  Future<void> loadDashboard() async {
    var response = await api.get(url: ApiConstants.dashboardApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      venue.value = VenueModel.fromJson(json['venue']);

      var stats = json['stats'];
      newRequests.value = stats['newRequests'];
      negotiating.value = stats['negotiating'];
      upcoming.value = stats['upcoming'];
      advancesReceived.value = stats['advancesReceived'];
      balanceToCollect.value = stats['balanceToCollect'];
      unreadCount.value = json['unreadNotifications'];

      // Jin requests par manager ka jawab chahiye (dashboard par 2 tak)
      List<BookingModel> list = [];
      for (var item in json['waitingForYou']) {
        if (list.length < 2) {
          list.add(BookingModel.fromJson(item));
        }
      }
      waiting.assignAll(list);
    }
    isLoading.value = false;
  }

  // "Good evening, Imran"
  String greeting() {
    final int hour = DateTime.now().hour;
    String part = 'Good evening';
    if (hour < 12) {
      part = 'Good morning';
    } else if (hour < 17) {
      part = 'Good afternoon';
    }
    return '$part, ${auth.firstName()}';
  }

  // "Banquet · Gulshan-e-Iqbal"
  String venueLine() {
    final VenueModel v = venue.value;
    if (v.area.isEmpty) {
      return '${v.type} · area not set';
    }
    return '${v.type} · ${v.area}';
  }

  // The orange dot on the bell
  bool hasNewNotification() {
    return unreadCount.value > 0;
  }

  // Profile ki Notifications row: "2 unread"
  String unreadText() {
    if (unreadCount.value == 0) {
      return 'All caught up';
    }
    return '${unreadCount.value} unread';
  }

  // Photos screen. Wapas aane par count taaza.
  Future<void> openMedia() async {
    await Get.to(() => const MediaManagerScreen(isSetup: false));
    loadDashboard();
  }

  // ── The green earnings card ──
  String advancesText() {
    return AppFormat.rupees(advancesReceived.value);
  }

  // "Rs 2,17,500 to collect at the venue · 1 upcoming event"
  String collectText() {
    final int count = upcoming.value;
    return '${AppFormat.rupees(balanceToCollect.value)} '
        'to collect at the venue · $count upcoming '
        'event${count == 1 ? '' : 's'}';
  }

  void openTab(int index) {
    Get.find<ManagerNavController>().changeIndex(index);
  }

  // Request kholo. Wapas aane par dashboard taaza.
  Future<void> openRequest(BookingModel booking) async {
    await Get.to(() => RequestDetailScreen(bookingId: booking.id));
    loadDashboard();
  }

  Future<void> openNotifications() async {
    await Get.to(() => const ManagerNotificationsScreen());
    loadDashboard();
  }

  Timer? refreshTimer;
  bool isRefreshing = false;

  Future<void> refreshLiveData() async {
    if (isRefreshing) return;
    if (!Get.isRegistered<ManagerNavController>()) return;
    if (Get.find<ManagerNavController>().currentIndex.value != 0) return;
    isRefreshing = true;
    await loadDashboard();
    isRefreshing = false;
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    super.onClose();
  }
}
