import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:hall_mate/controller/shared/location_helper.dart';
import 'package:latlong2/latlong.dart';

class VenueMapController extends GetxController {
  final LatLng venuePoint;

  VenueMapController(this.venuePoint);

  final LocationHelper location = LocationHelper();
  MapController mapController = MapController();

  Rxn<LatLng> myPoint = Rxn<LatLng>();
  RxList<LatLng> routePoints = <LatLng>[].obs;
  RxDouble routeKm = 0.0.obs;
  RxInt routeMinutes = 0.obs;
  RxBool isFindingRoute = false.obs;
  RxString routeMessage = ''.obs;

  bool isMapReady = false;

  void onMapReady() {
    isMapReady = true;
    findRoute();
  }

  Future<void> findRoute() async {
    if (isFindingRoute.value) return;
    isFindingRoute.value = true;
    routeMessage.value = '';

    var mine = await location.currentLocation();
    final LatLng? myLocation = mine.$1;
    if (myLocation == null) {
      isFindingRoute.value = false;
      routeMessage.value = '${mine.$2}. Showing the venue only.';
      return;
    }
    myPoint.value = myLocation;

    var route = await location.roadRoute(myLocation, venuePoint);
    isFindingRoute.value = false;
    if (route.$1.isEmpty) {
      routeMessage.value = 'Could not load the road route. Showing both places.';
    } else {
      routePoints.assignAll(route.$1);
      routeKm.value = route.$2 / 1000;
      routeMinutes.value = (route.$3 / 60).round();
    }
    showWholeRoute();
  }

  void showWholeRoute() {
    if (!isMapReady) return;
    List<LatLng> points = [venuePoint];
    if (myPoint.value != null) {
      points.add(myPoint.value!);
    }
    for (var point in routePoints) {
      points.add(point);
    }
    if (points.length < 2) {
      showVenue();
      return;
    }
    mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(70),
        maxZoom: 17,
      ),
    );
  }

  void showVenue() {
    if (!isMapReady) return;
    mapController.move(venuePoint, 16);
  }

  void zoomIn() {
    if (!isMapReady) return;
    mapController.move(mapController.camera.center, mapController.camera.zoom + 1);
  }

  void zoomOut() {
    if (!isMapReady) return;
    mapController.move(mapController.camera.center, mapController.camera.zoom - 1);
  }

  String routeText() {
    if (isFindingRoute.value) {
      return 'Finding the road route from your location…';
    }
    if (routeMessage.value.isNotEmpty) {
      return routeMessage.value;
    }
    if (routePoints.isEmpty) {
      return '';
    }
    return '${routeKm.value.toStringAsFixed(1)} km · about ${routeMinutes.value} min by car';
  }

  @override
  void onClose() {
    mapController.dispose();
    super.onClose();
  }
}
