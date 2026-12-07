import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/controller/shared/nav_controller.dart';
import 'package:hall_mate/controller/user/venue/filters_controller.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/model/venue_model.dart';

class VenueSearchController extends GetxController {
  final ApiController api = ApiController();
  // Made by SearchScreen just before this controller, so we only find it
  FiltersController filters = Get.find<FiltersController>();

  RxList<VenueModel> venues = <VenueModel>[].obs;
  RxBool isLoading = false.obs;
  RxInt totalFound = 0.obs; // server ka meta.total

  // Page by page (weather app jaisa)
  int page = 1;
  bool hasNext = true;
  int callNumber = 0; // har API call ka number (purane jawab pehchanne ke liye)
  ScrollController scrollController = ScrollController();

  // The search field's text. The field shows it, so what the user sees
  // and what the list is searching for are always the same.
  TextEditingController searchTextController = TextEditingController();

  // Search ka timer: har letter par API nahi, rukne ke baad
  Timer? searchTimer;
  String searchText = '';

  @override
  void onInit() {
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      if (scrollController.position.extentAfter < 150 && hasNext) {
        loadVenues();
      }
    });
    loadVenues(reset: true);
    super.onInit();
  }

  // Har letter par chalta hai. Purana timer cancel, naya 1.5 sec ka.
  // User 1.5 sec ruk gaya -> tab API call.
  void updateSearch(String text) {
    searchText = text;
    searchTimer?.cancel();
    searchTimer = Timer(const Duration(milliseconds: 1500), () {
      loadVenues(reset: true);
    });
  }

  // The search button on the keyboard: search now, don't wait 1.5 sec
  void searchNow() {
    searchTimer?.cancel();
    searchText = searchTextController.text;
    loadVenues(reset: true);
  }

  // From the Home search field: put the words in the field and search them
  void searchFor(String text) {
    searchTimer?.cancel();
    searchTextController.text = text;
    searchText = text;
    loadVenues(reset: true);
  }

  // Search tab opened from the bottom bar, or "Clear search":
  // no old words, all venues again. The filters stay (their chips are on screen).
  void clearSearch() {
    searchTimer?.cancel();
    searchTextController.clear();
    searchText = '';
    loadVenues(reset: true);
  }

  bool hasSearchText() {
    return searchText.trim().isNotEmpty;
  }

  // "Show venues" in the Filters sheet
  void showFilterResults() {
    final NavController nav = Get.find<NavController>();
    if (nav.currentIndex.value == 1) {
      // Sheet opened on Search: keep the words the user just typed
      loadVenues(reset: true);
    } else {
      // Sheet opened on Home: old words from before are not shown
      clearSearch();
    }
    // showTab (not changeIndex), so the list is not loaded twice
    nav.showTab(1);
  }

  // Search + saare filters -> query params
  Map<String, String> makeQuery() {
    Map<String, String> queryParams = {};

    if (searchText.trim().isNotEmpty) {
      queryParams.addAll({'search': searchText.trim()});
    }
    if (filters.selectedType() != '') {
      queryParams.addAll({'type': filters.selectedType()});
    }
    if (filters.selectedDate.value != null) {
      queryParams.addAll({'date': AppFormat.apiDate(filters.selectedDate.value!)});
    }
    if (filters.guests.value > 0) {
      queryParams.addAll({'guests': '${filters.guests.value}'});
    }
    if (filters.maxRent() > 0) {
      queryParams.addAll({'maxRent': '${filters.maxRent()}'});
    }
    if (filters.selectedAmenities.isNotEmpty) {
      // features=Parking,Generator
      queryParams.addAll({'features': filters.selectedAmenities.join(',')});
    }

    queryParams.addAll({'page': '$page', 'limit': '10'});
    return queryParams;
  }

  // GET /api/venues  (reset = naye filters, page 1 se)
  Future<void> loadVenues({bool reset = false}) async {
    if (reset) {
      venues.clear();
      page = 1;
      hasNext = true;
      isLoading.value = false; // naya filter: purani request ka intezar nahi
    }
    if (isLoading.value || !hasNext) return;

    isLoading.value = true;
    callNumber = callNumber + 1;
    final int myCall = callNumber;
    var response = await api.get(
      url: ApiConstants.venuesApi,
      isToken: true,
      queryParams: makeQuery(),
    );
    if (myCall != callNumber) return; // beech mein naya filter aa gaya, yeh purana jawab hai
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      for (var item in json['venues']) {
        venues.add(VenueModel.fromJson(item));
      }
      hasNext = json['meta']['hasNext'];
      totalFound.value = json['meta']['total'];
      page++;
    } else {
      var json = ApiController.readJson(response.$2);
      Get.snackbar('Search', '${json['message']}');
    }
    isLoading.value = false;
  }

  // "3 venues match" (server ka total)
  String resultText() {
    if (totalFound.value == 1) {
      return '1 venue matches';
    }
    return '${totalFound.value} venues match';
  }

  String emptyText() {
    return 'No venues match. Try other words or remove a filter.';
  }

  // Title: "Banquet venues" when a type is chosen, else "All venues"
  String title() {
    final String type = filters.selectedType();
    if (type == '') {
      return 'All venues';
    }
    return '$type venues';
  }

  // The line above the list
  String freeOnText() {
    if (filters.selectedDate.value == null) {
      return 'Any date · pick a date in Filters';
    }
    return 'Free on ${filters.dateText()}';
  }

  // One chip for every filter that is chosen
  List<Map<String, String>> activeChips() {
    List<Map<String, String>> chips = [];
    if (filters.selectedType() != '') {
      chips.add({'label': filters.selectedType(), 'kind': 'type'});
    }
    if (filters.selectedDate.value != null) {
      chips.add({'label': filters.dateText(), 'kind': 'date'});
    }
    if (filters.guests.value > 0) {
      chips.add({'label': '${filters.guests.value} guests', 'kind': 'guests'});
    }
    if (filters.maxRent() > 0) {
      chips.add({
        'label': 'Up to ${AppFormat.rupees(filters.maxRent())}',
        'kind': 'budget',
      });
    }
    for (var amenity in filters.selectedAmenities) {
      chips.add({'label': amenity, 'kind': 'amenity'});
    }
    return chips;
  }

  // Chip ka x: woh filter hatao, phir API se dobara
  void removeChip(Map<String, String> chip) {
    if (chip['kind'] == 'type') {
      filters.selectedTypeIndex.value = -1;
    } else if (chip['kind'] == 'date') {
      filters.selectedDate.value = null;
    } else if (chip['kind'] == 'guests') {
      filters.guests.value = 0;
    } else if (chip['kind'] == 'budget') {
      filters.selectedBudgetIndex.value = 0;
    } else if (chip['kind'] == 'amenity') {
      filters.selectedAmenities.remove(chip['label']);
    }
    loadVenues(reset: true);
  }

  void goToHomeTab() {
    Get.find<NavController>().changeIndex(0);
  }

  @override
  void onClose() {
    searchTimer?.cancel();
    scrollController.dispose();
    searchTextController.dispose();
    super.onClose();
  }
}