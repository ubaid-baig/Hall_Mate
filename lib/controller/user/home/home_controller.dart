import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';
import 'package:hall_mate/controller/shared/location_helper.dart';
import 'package:hall_mate/controller/shared/nav_controller.dart';
import 'package:hall_mate/controller/user/venue/favourite_controller.dart';
import 'package:hall_mate/controller/user/venue/venue_search_controller.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/view/user/home/notifications_screen.dart';

class HomeController extends GetxController {
  final ApiController api = ApiController();
  final AuthController auth = Get.find<AuthController>();

  // ── Lists jo screen dikhati hai (sab API se bharti hain) ──
  RxList<String> areas = <String>[].obs;
  RxList<VenueModel> featuredVenues = <VenueModel>[].obs;
  RxList<VenueModel> nearbyVenues = <VenueModel>[].obs;
  RxInt unreadCount = 0.obs;

  RxBool isFeaturedLoading = false.obs;
  int featuredCall = 0; // featured ki API call ka number
  RxBool isNearbyLoading = false.obs;

  // "Near you" page by page (weather app ki cities jaisa)
  int nearbyPage = 1;
  bool hasNext = true;
  int callNumber = 0; // har API call ka number (purane jawab pehchanne ke liye)
  ScrollController scrollController = ScrollController();

  // The search field on Home
  TextEditingController homeSearchController = TextEditingController();

  @override
  void onInit() {
    // Neeche pohanchne se 150 pehle -> agla page
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      if (scrollController.position.extentAfter < 150 && hasNext) {
        loadNearby();
      }
    });

    loadAreas();
    loadFeatured();
    detectLocation();
    loadUnreadCount();
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    Get.find<FavouriteController>().loadSaved(); // dil (hearts) ke liye
    super.onInit();
  }

  // "Ali" in "Hi Ali, let's find your venue"
  String userName() {
    return auth.firstName();
  }

  // ── Areas: GET /api/options (weather app ke region chips jaisa) ──
  Future<void> loadAreas() async {
    var response = await api.get(url: ApiConstants.optionsApi);
    areasFailed = response.$1 != 200;
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      areas.clear();
      for (var item in json['areas']) {
        areas.add(item);
      }
    }
  }

  bool areasFailed = false;
  bool featuredFailed = false;
  bool nearbyFailed = false;

  RxString selectedArea = ''.obs;

  final LocationHelper location = LocationHelper();
  static const String defaultArea = 'Gulshan-e-Iqbal';
  RxString locationText = 'Detecting location…'.obs;
  RxBool isDetecting = false.obs;
  String placeText = '';
  int locationCall = 0;
  Timer? refreshTimer;

  Future<void> detectLocation() async {
    locationCall = locationCall + 1;
    final int myCall = locationCall;
    isDetecting.value = true;
    locationText.value = 'Detecting location…';
    nearbyVenues.clear();
    isNearbyLoading.value = true;

    var mine = await location.currentLocation();
    if (myCall != locationCall) return;

    final myPoint = mine.$1;
    if (myPoint == null) {
      isDetecting.value = false;
      Get.snackbar('Location', '${mine.$2}. Showing $defaultArea, pick another area any time.');
      selectArea(defaultArea);
      return;
    }

    final Map<String, dynamic> address = await location.readAddress(myPoint);
    if (myCall != locationCall) return;

    String area = location.areaFromAddress(address);
    if (address.isEmpty) {
      area = location.nearestArea(myPoint);
    }
    final String place = location.placeFromAddress(address);

    isDetecting.value = false;
    selectedArea.value = area;
    if (place.isNotEmpty) {
      placeText = place;
    } else if (area.isNotEmpty) {
      placeText = '$area, Karachi';
    } else {
      placeText = 'Your location';
    }
    locationText.value = placeText;
    loadNearby(reset: true);
  }

  void chooseArea(String area) {
    locationCall = locationCall + 1;
    isDetecting.value = false;
    selectArea(area);
  }

  String nearYouText() {
    if (selectedArea.value.isNotEmpty) {
      return selectedArea.value;
    }
    return placeText;
  }

  void refreshLiveData() {
    if (!Get.isRegistered<NavController>()) return;
    if (Get.find<NavController>().currentIndex.value != 0) return;
    loadUnreadCount();
    if (areasFailed) {
      loadAreas();
    }
    if (featuredFailed && !isFeaturedLoading.value) {
      loadFeatured();
    }
    if (nearbyFailed && !isNearbyLoading.value && !isDetecting.value) {
      loadNearby(reset: true);
    }
  }

  // Naya area -> "Near you" dobara page 1 se
  void selectArea(String area) {
    selectedArea.value = area;
    placeText = '';
    locationText.value = '$area, Karachi';
    loadNearby(reset: true);
  }

  // ── Browse by type ── -1 = all types
  List<String> venueTypes = ['Ballroom', 'Banquet', 'Outdoor'];

  RxInt selectedTypeIndex = (-1).obs;

  // Type tap -> sirf woh type. Dobara tap -> sab. Phir dono lists API se.
  void selectType(int index) {
    if (selectedTypeIndex.value == index) {
      selectedTypeIndex.value = -1;
    } else {
      selectedTypeIndex.value = index;
    }
    loadFeatured();
    loadNearby(reset: true);
  }

  // Chuni hui type ko query mein daalo (koi type nahi to kuch nahi)
  void addTypeTo(Map<String, String> queryParams) {
    if (selectedTypeIndex.value != -1) {
      queryParams.addAll({'type': venueTypes[selectedTypeIndex.value]});
    }
  }

  // ── Featured: best rated pehle, sirf 10 ──
  Future<void> loadFeatured() async {
    Map<String, String> queryParams = {'page': '1', 'limit': '10'};
    addTypeTo(queryParams);

    isFeaturedLoading.value = true;
    featuredCall = featuredCall + 1;
    final int myCall = featuredCall;
    var response = await api.get(
      url: ApiConstants.venuesApi,
      isToken: true,
      queryParams: queryParams,
    );
    if (myCall != featuredCall) return; // type badal gayi, purana jawab
    featuredFailed = response.$1 != 200;
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      List<VenueModel> list = [];
      for (var item in json['venues']) {
        list.add(VenueModel.fromJson(item));
      }
      featuredVenues.assignAll(list);
    }
    isFeaturedLoading.value = false;
  }

  // ── Near you: chuna hua area, page by page ──
  Future<void> loadNearby({bool reset = false}) async {
    if (reset) {
      nearbyVenues.clear();
      nearbyPage = 1;
      hasNext = true;
      isNearbyLoading.value = false; // naya filter: purani request ka intezar nahi
    }
    if (selectedArea.value.isEmpty) {
      callNumber = callNumber + 1;
      hasNext = false;
      isNearbyLoading.value = false;
      return;
    }
    if (isNearbyLoading.value || !hasNext) return;

    Map<String, String> queryParams = {
      'area': selectedArea.value,
      'page': '$nearbyPage',
      'limit': '10',
    };
    addTypeTo(queryParams);

    isNearbyLoading.value = true;
    callNumber = callNumber + 1;
    final int myCall = callNumber;
    var response = await api.get(
      url: ApiConstants.venuesApi,
      isToken: true,
      queryParams: queryParams,
    );
    if (myCall != callNumber) return; // beech mein naya filter aa gaya, yeh purana jawab hai
    nearbyFailed = response.$1 != 200;
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      for (var item in json['venues']) {
        nearbyVenues.add(VenueModel.fromJson(item));
      }
      hasNext = json['meta']['hasNext'];
      nearbyPage++;
    }
    isNearbyLoading.value = false;
  }

  // ── Bell ka orange dot: sirf unreadCount chahiye, is liye limit 1 ──
  Future<void> loadUnreadCount() async {
    var response = await api.get(
      url: ApiConstants.notificationsApi,
      isToken: true,
      queryParams: {'page': '1', 'limit': '1'},
    );
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      unreadCount.value = json['unreadCount'];
    }
  }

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

  // Notifications screen kholo. Wapas aane par dot ka number taaza.
  Future<void> openNotifications() async {
    await Get.to(() => NotificationsScreen());
    loadUnreadCount();
  }

  // "See all": the Search tab, fresh (all venues)
  void openSearchTab() {
    Get.find<NavController>().changeIndex(1);
  }

  // The search button on the keyboard, in the Home search field.
  // The words go to the Search tab, which shows them and their results.
  void searchFromHome() {
    final String text = homeSearchController.text.trim();
    homeSearchController.clear(); // Home stays clean for next time
    Get.find<VenueSearchController>().searchFor(text);
    Get.find<NavController>().showTab(1);
  }

  String emptyText() {
    if (selectedTypeIndex.value == -1) {
      return 'No venues here yet';
    }
    return 'No ${venueTypes[selectedTypeIndex.value]} venues here yet';
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    scrollController.dispose();
    homeSearchController.dispose();
    super.onClose();
  }
}