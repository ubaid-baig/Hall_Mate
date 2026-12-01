import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/controller/shared/app_data_controller.dart';
import 'package:hall_mate/model/venue_model.dart';

// The saved venues (the hearts). Created once in main.dart,
// because Home, Search, Venue detail, Saved venues and Profile all use it.
class FavouriteController extends GetxController {
  final AppDataController data = Get.find<AppDataController>();
  final ApiController api = ApiController();

  // The ids of the venues the logged-in customer saved
  RxList<String> savedIds = <String>[].obs;

  // After login: the server marks every saved venue with isFavourite
  void loadSaved() {
    List<String> ids = [];
    for (var venue in data.venues) {
      if (venue.isFavourite) {
        ids.add(venue.id);
      }
    }
    savedIds.assignAll(ids);
  }

  bool isSaved(String venueId) {
    return savedIds.contains(venueId);
  }

  // The heart changes straight away. If the server says no, it changes back.
  Future<void> toggleFavourite(String venueId) async {
    final bool wasSaved = savedIds.contains(venueId);
    if (wasSaved) {
      savedIds.remove(venueId);
    } else {
      savedIds.add(venueId);
    }

    var response = await api.post(
      url: '${ApiConstants.favouritesApi}/$venueId',
      isToken: true,
    );

    if (response.$1 != 200 && response.$1 != 201) {
      if (wasSaved) {
        savedIds.add(venueId);
      } else {
        savedIds.remove(venueId);
      }
      var json = ApiController.readJson(response.$2);
      Get.snackbar('Not saved', '${json['message']}');
    }
  }

  // The saved venues (only the ones customers can still see)
  List<VenueModel> savedVenues() {
    List<VenueModel> result = [];
    for (var id in savedIds) {
      for (var venue in data.venues) {
        if (venue.id == id) {
          result.add(venue);
        }
      }
    }
    return result;
  }

  // ── Filter chips on the Saved venues screen ──
  List<String> filters = ['All', 'Banquet', 'Ballroom', 'Outdoor'];
  RxInt selectedFilterIndex = 0.obs;

  void selectFilter(int index) {
    selectedFilterIndex.value = index;
  }

  List<VenueModel> filteredVenues() {
    if (selectedFilterIndex.value == 0) {
      return savedVenues();
    }
    final String selectedType = filters[selectedFilterIndex.value];
    List<VenueModel> result = [];
    for (var venue in savedVenues()) {
      if (venue.type == selectedType) {
        result.add(venue);
      }
    }
    return result;
  }

  String countText() {
    if (savedIds.length == 1) {
      return '1 venue';
    }
    return '${savedIds.length} venues';
  }

  String emptyText() {
    if (selectedFilterIndex.value == 0) {
      return 'No saved venues yet. Tap a heart to save one.';
    }
    return 'No saved ${filters[selectedFilterIndex.value]} venues';
  }
}
