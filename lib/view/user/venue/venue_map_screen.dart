import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/constants/map_constants.dart';
import 'package:hall_mate/controller/user/venue/venue_map_controller.dart';
import 'package:hall_mate/widgets/common/map_round_button.dart';
import 'package:hall_mate/widgets/common/venue_map_marker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class VenueMapScreen extends StatelessWidget {
  final String venueId;
  final String venueName;
  final String addressText;
  final double latitude;
  final double longitude;

  VenueMapScreen({
    super.key,
    required this.venueId,
    required this.venueName,
    required this.addressText,
    required this.latitude,
    required this.longitude,
  });

  final String mapTag = '${DateTime.now().microsecondsSinceEpoch}';

  late final VenueMapController controller = Get.put(
    VenueMapController(LatLng(latitude, longitude)),
    tag: '$venueId-$mapTag',
  );

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bgSurface,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: controller.mapController,
                  options: MapOptions(
                    initialCenter: controller.venuePoint,
                    initialZoom: 16,
                    minZoom: 5,
                    maxZoom: 19,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onMapReady: () {
                      controller.onMapReady();
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: MapConstants.tileUrl,
                      userAgentPackageName: MapConstants.userAgent,
                    ),
                    Obx(
                      () => PolylineLayer(
                        polylines: [
                          if (controller.routePoints.isNotEmpty)
                            Polyline(
                              points: controller.routePoints.toList(),
                              strokeWidth: 5,
                              color: colors.mapRoute,
                            ),
                        ],
                      ),
                    ),
                    Obx(
                      () => MarkerLayer(
                        markers: [
                          if (controller.myPoint.value != null)
                            Marker(
                              point: controller.myPoint.value!,
                              width: 22,
                              height: 22,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: colors.mapUserDot,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          Marker(
                            point: controller.venuePoint,
                            width: 52,
                            height: 52,
                            child: const VenueMapMarker(size: 52),
                          ),
                        ],
                      ),
                    ),
                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution(
                          'OpenStreetMap contributors',
                          onTap: () {
                            launchUrl(Uri.parse(MapConstants.copyrightUrl));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.04,
                      vertical: 10,
                    ),
                    child: MapRoundButton(
                      icon: Icons.arrow_back,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
                Positioned(
                  right: sw * 0.04,
                  bottom: 16,
                  child: Column(
                    children: [
                      MapRoundButton(
                        icon: Icons.add,
                        onTap: () {
                          controller.zoomIn();
                        },
                      ),
                      const SizedBox(height: 10),
                      MapRoundButton(
                        icon: Icons.remove,
                        onTap: () {
                          controller.zoomOut();
                        },
                      ),
                      const SizedBox(height: 10),
                      MapRoundButton(
                        icon: Icons.location_on_outlined,
                        onTap: () {
                          controller.showVenue();
                        },
                      ),
                      const SizedBox(height: 10),
                      Obx(
                        () => MapRoundButton(
                          icon: Icons.alt_route,
                          isBusy: controller.isFindingRoute.value,
                          onTap: () {
                            if (controller.myPoint.value == null) {
                              controller.findRoute();
                            } else {
                              controller.showWholeRoute();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: colors.bgSurface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(sw * 0.05, 16, sw * 0.05, 16),
                child: Row(
                  children: [
                    const VenueMapMarker(size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(venueName, style: AppTextStyles.titleLarge()),
                          const SizedBox(height: 2),
                          Text(
                            addressText,
                            style: AppTextStyles.bodySmall(
                              color: colors.textSecondary,
                            ),
                          ),
                          Obx(
                            () => controller.routeText().isEmpty
                                ? const SizedBox()
                                : Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.directions_car_outlined,
                                          size: 16,
                                          color: colors.mapRoute,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            controller.routeText(),
                                            style: AppTextStyles.labelSmall(
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
