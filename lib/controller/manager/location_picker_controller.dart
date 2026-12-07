import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/map_constants.dart';
import 'package:hall_mate/controller/shared/location_helper.dart';
import 'package:latlong2/latlong.dart';

class LocationPickerController extends GetxController {
  final double? startLatitude;
  final double? startLongitude;

  LocationPickerController({this.startLatitude, this.startLongitude});

  final LocationHelper location = LocationHelper();
  MapController mapController = MapController();

  Rx<LatLng> picked = MapConstants.karachiCenter.obs;
  RxString address = ''.obs;
  RxBool isFindingAddress = true.obs;
  RxBool isLocating = false.obs;

  Timer? addressTimer;
  int addressCall = 0;
  bool isMapReady = false;

  @override
  void onInit() {
    if (hasStartPoint()) {
      picked.value = LatLng(startLatitude!, startLongitude!);
    }
    super.onInit();
  }

  bool hasStartPoint() {
    return startLatitude != null && startLongitude != null;
  }

  double startZoom() {
    return hasStartPoint() ? 17 : 13;
  }

  void onMapReady() {
    isMapReady = true;
    loadAddress();
    if (!hasStartPoint()) {
      goToMyLocation();
    }
  }

  void onMapMoved(LatLng center) {
    picked.value = center;
    isFindingAddress.value = true;
    addressTimer?.cancel();
    addressTimer = Timer(const Duration(milliseconds: 800), () {
      loadAddress();
    });
  }

  Future<void> loadAddress() async {
    isFindingAddress.value = true;
    addressCall = addressCall + 1;
    final int myCall = addressCall;
    final String text = await location.addressOf(picked.value);
    if (myCall != addressCall) return;
    address.value = text;
    isFindingAddress.value = false;
  }

  String addressText() {
    if (isFindingAddress.value) {
      return 'Finding the address…';
    }
    if (address.value.isEmpty) {
      return 'No street name here. You can still use this spot.';
    }
    return address.value;
  }

  Future<void> goToMyLocation() async {
    if (isLocating.value) return;
    isLocating.value = true;
    var result = await location.currentLocation();
    isLocating.value = false;

    final LatLng? point = result.$1;
    if (point == null) {
      Get.snackbar('Location', result.$2);
      return;
    }
    if (!location.isInKarachi(point)) {
      Get.snackbar('Outside Karachi', 'Move the map and pin your venue inside Karachi');
      return;
    }
    if (isMapReady) {
      mapController.move(point, 17);
      onMapMoved(point);
    }
  }

  void zoomIn() {
    if (!isMapReady) return;
    mapController.move(mapController.camera.center, mapController.camera.zoom + 1);
  }

  void zoomOut() {
    if (!isMapReady) return;
    mapController.move(mapController.camera.center, mapController.camera.zoom - 1);
  }

  Map<String, dynamic>? confirmedLocation() {
    if (!location.isInKarachi(picked.value)) {
      Get.snackbar('Outside Karachi', 'Please pin your venue inside Karachi');
      return null;
    }
    if (isFindingAddress.value) {
      Get.snackbar('Please wait', 'Still finding the address of this spot');
      return null;
    }
    return {
      'latitude': picked.value.latitude,
      'longitude': picked.value.longitude,
      'address': address.value.isEmpty ? 'Pinned on the map' : address.value,
    };
  }

  @override
  void onClose() {
    addressTimer?.cancel();
    mapController.dispose();
    super.onClose();
  }
}
