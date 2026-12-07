import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/venue_model.dart';

// The saved venues (the hearts). Created once in main.dart,
// because Home, Search, Venue detail and Saved venues all use it.
class FavouriteController extends GetxController {
  final ApiController api = ApiController();

  // Saved venues ki ids -> har card ka dil inhi se laal hota hai
  RxList<String> savedIds = <String>[].obs;

  // Saved venues screen ki list (chip ke hisaab se)
  RxList<VenueModel> savedVenues = <VenueModel>[].obs;
  RxBool isLoading = false.obs;
  int callNumber = 0; // har API call ka number

  // ── Filter chips on the Saved venues screen ──
  List<String> filters = ['All', 'Banquet', 'Ballroom', 'Outdoor'];
  RxInt selectedFilterIndex = 0.obs;

  // GET /api/favourites (type ho to ?type=Banquet)
  Future<void> loadSaved() async {
    Map<String, String> queryParams = {};
    if (selectedFilterIndex.value != 0) {
      queryParams.addAll({'type': filters[selectedFilterIndex.value]});
    }

    isLoading.value = true;
    callNumber = callNumber + 1;
    final int myCall = callNumber;
    var response = await api.get(
      url: ApiConstants.favouritesApi,
      isToken: true,
      queryParams: queryParams,
    );
    if (myCall != callNumber) return; // chip badal gaya, purana jawab
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      List<VenueModel> list = [];
      for (var item in json['venues']) {
        list.add(VenueModel.fromJson(item));
      }
      savedVenues.assignAll(list);

      // "All" ho tabhi poori ids milti hain
      if (selectedFilterIndex.value == 0) {
        List<String> ids = [];
        for (var venue in list) {
          ids.add(venue.id);
        }
        savedIds.assignAll(ids);
      }
    }
    isLoading.value = false;
  }

  void selectFilter(int index) {
    selectedFilterIndex.value = index;
    loadSaved();
  }

  bool isSaved(String venueId) {
    return savedIds.contains(venueId);
  }

  // Dil foran badal jaata hai. Server mana kare to wapas.
  Future<void> toggleFavourite(String venueId) async {
    final bool wasSaved = savedIds.contains(venueId);
    if (wasSaved) {
      savedIds.remove(venueId);
      savedVenues.removeWhere((venue) => venue.id == venueId);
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
