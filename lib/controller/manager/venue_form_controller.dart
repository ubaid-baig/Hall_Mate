import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/view/manager/venue/location_picker_screen.dart';
import 'package:hall_mate/view/manager/venue/media_manager_screen.dart';

// One form for every venue type. Only the 3 switches in the
// "<type> details" card change with the type (Banquet, Ballroom, Outdoor).
class VenueFormController extends GetxController {
  final ApiController api = ApiController();

  Rx<VenueModel> venue = VenueModel.empty('').obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    loadAreas();
    loadVenue();
    super.onInit();
  }

  // ── Text fields ──
  TextEditingController nameController = TextEditingController();
  TextEditingController addressController = TextEditingController();
  TextEditingController rentController = TextEditingController();
  TextEditingController minGuestsController = TextEditingController();
  TextEditingController maxGuestsController = TextEditingController();
  TextEditingController aboutController = TextEditingController();

  // ── Area: wahi list jis se customers search karte hain (GET /api/options) ──
  RxString selectedArea = ''.obs;
  RxList<String> areas = <String>[].obs;

  Future<void> loadAreas() async {
    var response = await api.get(url: ApiConstants.optionsApi);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      areas.clear();
      for (var item in json['areas']) {
        areas.add(item);
      }
    }
  }

  void selectArea(String area) {
    selectedArea.value = area;
  }

  Rxn<double> latitude = Rxn<double>();
  Rxn<double> longitude = Rxn<double>();
  RxString locationAddress = ''.obs;
  RxBool showLocationError = false.obs;

  bool hasLocation() {
    return latitude.value != null && longitude.value != null;
  }

  String locationText() {
    if (!hasLocation()) {
      return 'Pick on the map';
    }
    if (locationAddress.value.isEmpty) {
      return 'Pinned on the map';
    }
    return locationAddress.value;
  }

  Future<void> openLocationPicker() async {
    var result = await Get.to(
      () => LocationPickerScreen(
        startLatitude: latitude.value,
        startLongitude: longitude.value,
      ),
    );
    if (result is Map) {
      latitude.value = result['latitude'];
      longitude.value = result['longitude'];
      locationAddress.value = result['address'];
      showLocationError.value = false;
    }
  }

  // ── Required lengths (the server checks the same numbers) ──
  // Full address: at least 10 letters, so "abc" is not accepted
  static const int addressMinLength = 10;
  // About: at least 30 letters, at most 600
  static const int aboutMinLength = 30;
  static const int aboutMaxLength = 600;

  // ── About: live "120 / 600" counter ──
  RxInt aboutLength = 0.obs;

  void updateAboutLength(String text) {
    aboutLength.value = text.length;
  }

  // ── The switches of each venue type ──
  // These names are the same ones customers filter by.
  Map<String, List<String>> featuresByType = {
    'Banquet': ['Family hall', 'Parking', 'Generator'],
    'Ballroom': ['Stage', 'Sound system', 'Valet'],
    'Outdoor': ['Marquee', 'Generator', 'Lighting'],
  };

  Map<String, String> featureNotes = {
    'Family hall': 'Ladies and families can sit apart',
    'Parking': 'On-site parking for guests',
    'Generator': 'Backup power for lights and sound',
    'Stage': 'Fixed stage with a dance floor',
    'Sound system': 'Speakers and wireless mics',
    'Valet': 'Valet parking at the entrance',
    'Marquee': 'Covered marquee if it rains',
    'Lighting': 'Fairy lights and floodlights',
  };

  // The switches that are on
  RxList<String> selectedFeatures = <String>[].obs;

  List<String> typeFeatures() {
    return featuresByType[venue.value.type] ?? [];
  }

  String featureNote(String feature) {
    return featureNotes[feature] ?? '';
  }

  void toggleFeature(String feature, bool isOn) {
    if (isOn) {
      selectedFeatures.add(feature);
    } else {
      selectedFeatures.remove(feature);
    }
  }

  // GET /api/manager/venue -> venue ki saved values fields mein
  Future<void> loadVenue() async {
    isLoading.value = true;
    var response = await api.get(url: ApiConstants.managerVenueApi, isToken: true);
    if (response.$1 != 200) {
      isLoading.value = false;
      return;
    }
    var json = ApiController.readJson(response.$2);
    venue.value = VenueModel.fromJson(json['venue']);

    final VenueModel v = venue.value;
    nameController.text = v.name;
    addressController.text = v.address;
    latitude.value = v.latitude;
    longitude.value = v.longitude;
    locationAddress.value = v.locationAddress;
    showLocationError.value = false;
    rentController.text = v.rent == 0 ? '' : '${v.rent}';
    minGuestsController.text = '${v.minGuests}';
    maxGuestsController.text = '${v.maxGuests}';
    aboutController.text = v.about;
    selectedArea.value = v.area;
    selectedFeatures.assignAll(v.features);
    aboutLength.value = v.about.length;
    isLoading.value = false;
  }

  // Photos screen se wapas -> sirf venue (photos ka count) taaza.
  // Fields nahi chhedte, taake likha hua na mite.
  Future<void> refreshVenue() async {
    var response = await api.get(url: ApiConstants.managerVenueApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      venue.value = VenueModel.fromJson(json['venue']);
    }
  }

  RxBool isSaving = false.obs;

  // Checks the form from top to bottom, then sends it to the server.
  // true = saved. false = something is missing or the server said no.
  Future<bool> save() async {
    final String name = nameController.text.trim();
    final String address = addressController.text.trim();
    final int rent = int.tryParse(rentController.text.replaceAll(',', '')) ?? 0;
    final int minGuests = int.tryParse(minGuestsController.text) ?? 0;
    final int maxGuests = int.tryParse(maxGuestsController.text) ?? 0;
    final String about = aboutController.text.trim();

    if (name.isEmpty) {
      Get.snackbar('Venue name', 'Please enter the name of your venue');
      return false;
    }
    if (selectedArea.value.isEmpty) {
      Get.snackbar('Area', 'Please pick the area of your venue');
      return false;
    }
    // Empty or too short: customers can't find the venue with it
    if (address.length < addressMinLength) {
      Get.snackbar(
        'Full address',
        'Please enter the full address (street, block and a landmark)',
      );
      return false;
    }
    if (!hasLocation()) {
      showLocationError.value = true;
      Get.snackbar('Venue location', 'Please pick your venue location on the map');
      return false;
    }
    if (rent <= 0) {
      Get.snackbar('Rent', 'Please enter the rent for one event');
      return false;
    }
    if (minGuests <= 0 || maxGuests < minGuests) {
      Get.snackbar('Guests', 'Max guests must be more than min guests');
      return false;
    }
    // Empty or too short: the venue page would show an empty "About"
    if (about.length < aboutMinLength) {
      Get.snackbar(
        'Description',
        'Please write at least $aboutMinLength letters about your venue',
      );
      return false;
    }
    if (about.length > aboutMaxLength) {
      Get.snackbar('Description', 'Please keep it under $aboutMaxLength letters');
      return false;
    }
    if (isSaving.value) {
      return false;
    }

    // PUT /api/manager/venue (body ki keys wohi jo server parhta hai)
    isSaving.value = true;
    var response = await api.put(
      url: ApiConstants.managerVenueApi,
      isToken: true,
      body: {
        'name': name,
        'area': selectedArea.value,
        'address': address,
        'latitude': latitude.value,
        'longitude': longitude.value,
        'locationAddress': locationAddress.value,
        'rent': rent,
        'minGuests': minGuests,
        'maxGuests': maxGuests,
        'about': about,
        'features': List<String>.from(selectedFeatures),
      },
    );
    isSaving.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      venue.value = VenueModel.fromJson(json['venue']);
      return true;
    }
    Get.snackbar('Not saved', '${json['message']}');
    return false;
  }

  // "Save changes" (venue already set up)
  Future<void> saveChanges() async {
    if (await save()) {
      Get.snackbar('Saved', 'Customers now see the new details');
    }
  }

  // "Save & continue" (first setup): next is Photos & videos
  Future<void> saveAndContinue() async {
    if (await save()) {
      Get.to(() => const MediaManagerScreen(isSetup: true));
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    addressController.dispose();
    rentController.dispose();
    minGuestsController.dispose();
    maxGuestsController.dispose();
    aboutController.dispose();
    super.onClose();
  }
}