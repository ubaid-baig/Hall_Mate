import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hall_mate/constants/map_constants.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LocationHelper {
  static const Duration timeLimit = Duration(seconds: 15);

  Future<(LatLng?, String)> currentLocation() async {
    try {
      bool isServiceOn = await Geolocator.isLocationServiceEnabled();
      if (!isServiceOn) {
        return (null, 'Location is turned off on this phone');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return (null, 'Location permission was not given');
      }
      if (permission == LocationPermission.deniedForever) {
        return (null, 'Location is blocked for Hall Mate. Allow it in the phone settings');
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(timeLimit);
      return (LatLng(position.latitude, position.longitude), '');
    } catch (e) {
      return (null, 'Could not find your location');
    }
  }

  static LatLngBounds karachiBounds() {
    return LatLngBounds(
      const LatLng(MapConstants.minLatitude, MapConstants.minLongitude),
      const LatLng(MapConstants.maxLatitude, MapConstants.maxLongitude),
    );
  }

  bool isInKarachi(LatLng point) {
    return point.latitude >= MapConstants.minLatitude &&
        point.latitude <= MapConstants.maxLatitude &&
        point.longitude >= MapConstants.minLongitude &&
        point.longitude <= MapConstants.maxLongitude;
  }

  String nearestArea(LatLng point) {
    const Distance distance = Distance();
    String bestArea = '';
    double bestKm = MapConstants.areaRadiusKm;
    for (var entry in MapConstants.areaCenters.entries) {
      final double km = distance.as(LengthUnit.Kilometer, point, entry.value);
      if (km <= bestKm) {
        bestKm = km;
        bestArea = entry.key;
      }
    }
    return bestArea;
  }

  Future<Map<String, dynamic>> readAddress(LatLng point) async {
    try {
      Uri uri = Uri.parse(MapConstants.addressApi).replace(
        queryParameters: {
          'format': 'jsonv2',
          'lat': '${point.latitude}',
          'lon': '${point.longitude}',
          'zoom': '18',
          'addressdetails': '1',
        },
      );
      var response = await http.get(
        uri,
        headers: {'User-Agent': MapConstants.userAgent, 'Accept-Language': 'en'},
      ).timeout(timeLimit);
      if (response.statusCode != 200) {
        return {};
      }
      var json = jsonDecode(response.body);
      if (json['address'] == null) {
        return {};
      }
      return Map<String, dynamic>.from(json['address']);
    } catch (e) {
      return {};
    }
  }

  Future<String> addressOf(LatLng point) async {
    final Map<String, dynamic> address = await readAddress(point);
    List<String> parts = [];
    for (String key in ['house_number', 'road', 'neighbourhood', 'suburb', 'city_district']) {
      final String value = '${address[key] ?? ''}'.trim();
      if (value.isNotEmpty && !parts.contains(value)) {
        parts.add(value);
      }
    }
    if (parts.isEmpty) {
      return '';
    }
    parts.add('Karachi');
    return parts.join(', ');
  }

  Future<String> placeName(LatLng point) async {
    final Map<String, dynamic> address = await readAddress(point);
    String place = '';
    for (String key in ['suburb', 'neighbourhood', 'city_district', 'town', 'city']) {
      final String value = '${address[key] ?? ''}'.trim();
      if (place.isEmpty && value.isNotEmpty) {
        place = value;
      }
    }
    if (place.isEmpty) {
      return '';
    }
    final String city = '${address['city'] ?? ''}'.trim();
    if (city.isEmpty || city == place) {
      return place;
    }
    return '$place, $city';
  }

  Future<(List<LatLng>, double, double)> roadRoute(LatLng from, LatLng to) async {
    try {
      final String url =
          '${MapConstants.routeApi}/${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
      Uri uri = Uri.parse(url).replace(
        queryParameters: {'overview': 'full', 'geometries': 'geojson'},
      );
      var response = await http.get(uri).timeout(timeLimit);
      if (response.statusCode != 200) {
        return (<LatLng>[], 0.0, 0.0);
      }
      var json = jsonDecode(response.body);
      if (json['routes'] == null || json['routes'].isEmpty) {
        return (<LatLng>[], 0.0, 0.0);
      }
      var route = json['routes'][0];
      List<LatLng> points = [];
      for (var item in route['geometry']['coordinates']) {
        points.add(LatLng((item[1] as num).toDouble(), (item[0] as num).toDouble()));
      }
      return (
        points,
        (route['distance'] as num).toDouble(),
        (route['duration'] as num).toDouble(),
      );
    } catch (e) {
      return (<LatLng>[], 0.0, 0.0);
    }
  }
}
