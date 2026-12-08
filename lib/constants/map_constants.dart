import 'package:latlong2/latlong.dart';

class MapConstants {
  static const String tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgent = 'com.hallmate.app.hall_mate';
  static const String routeApi = 'https://router.project-osrm.org/route/v1/driving';
  static const String addressApi = 'https://nominatim.openstreetmap.org/reverse';
  static const String copyrightUrl = 'https://openstreetmap.org/copyright';

  static const LatLng karachiCenter = LatLng(24.8607, 67.0011);

  static const double minLatitude = 24.70;
  static const double maxLatitude = 25.30;
  static const double minLongitude = 66.60;
  static const double maxLongitude = 67.60;

  static const double areaRadiusKm = 2.5;

  static const Map<String, List<String>> areaNames = {
    'Gulshan-e-Iqbal': ['gulshan e iqbal', 'gulshan iqbal'],
    'Clifton': ['clifton'],
    'DHA': ['dha', 'defence housing', 'defense housing', 'd h a'],
    'North Nazimabad': ['north nazimabad'],
    'PECHS': ['pechs', 'p e c h s', 'pakistan employees co operative housing'],
    'Bahadurabad': ['bahadurabad'],
  };

  static const Map<String, LatLng> areaCenters = {
    'Gulshan-e-Iqbal': LatLng(24.9180, 67.0971),
    'Clifton': LatLng(24.8138, 67.0300),
    'DHA': LatLng(24.8000, 67.0650),
    'North Nazimabad': LatLng(24.9420, 67.0430),
    'PECHS': LatLng(24.8700, 67.0640),
    'Bahadurabad': LatLng(24.8820, 67.0700),
  };
}
