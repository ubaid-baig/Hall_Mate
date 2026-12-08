import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hall_mate/constants/map_constants.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LocationHelper {
  static const Duration timeLimit = Duration(seconds: 15);
  static const Duration gpsTimeLimit = Duration(seconds: 20);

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

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
        ).timeout(gpsTimeLimit);
      } catch (e) {
        position = await Geolocator.getLastKnownPosition();
      }
      if (position == null) {
        return (null, 'Could not find your location. Try again near a window or outside');
      }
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

  String placeFromAddress(Map<String, dynamic> address) {
    List<String> parts = [];
    for (String key in ['neighbourhood', 'suburb', 'quarter', 'city_district']) {
      final String value = '${address[key] ?? ''}'.trim();
      if (value.isNotEmpty && !parts.contains(value) && parts.length < 2) {
        parts.add(value);
      }
    }
    String city = '';
    for (String key in ['city', 'town', 'state']) {
      final String value = '${address[key] ?? ''}'.trim();
      if (city.isEmpty && value.isNotEmpty) {
        city = value;
      }
    }
    if (city.isNotEmpty && !parts.contains(city)) {
      parts.add(city);
    }
    return parts.join(', ');
  }

  String simpleText(String text) {
    String result = text.toLowerCase();
    for (String mark in ['-', '.', ',', '_']) {
      result = result.replaceAll(mark, ' ');
    }
    return ' ${result.split(' ').where((word) => word.isNotEmpty).join(' ')} ';
  }

  String areaFromAddress(Map<String, dynamic> address) {
    for (String key in ['neighbourhood', 'suburb', 'quarter', 'residential', 'city_district']) {
      final String place = simpleText('${address[key] ?? ''}');
      for (var entry in MapConstants.areaNames.entries) {
        for (String name in entry.value) {
          if (place.contains(' $name ')) {
            return entry.key;
          }
        }
      }
    }
    return '';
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
