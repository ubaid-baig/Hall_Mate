import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/constants/map_constants.dart';
import 'package:hall_mate/controller/manager/location_picker_controller.dart';
import 'package:hall_mate/controller/shared/location_helper.dart';
import 'package:hall_mate/widgets/common/action_button.dart';
import 'package:hall_mate/widgets/common/map_round_button.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationPickerScreen extends StatelessWidget {
  final double? startLatitude;
  final double? startLongitude;

  LocationPickerScreen({super.key, this.startLatitude, this.startLongitude});

  final String pickerTag = '${DateTime.now().microsecondsSinceEpoch}';

  late final LocationPickerController controller = Get.put(
    LocationPickerController(
      startLatitude: startLatitude,
      startLongitude: startLongitude,
    ),
    tag: pickerTag,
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
                    initialCenter: controller.picked.value,
                    initialZoom: controller.startZoom(),
                    minZoom: 10,
                    maxZoom: 19,
                    cameraConstraint: CameraConstraint.containCenter(
                      bounds: LocationHelper.karachiBounds(),
                    ),
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onMapReady: () {
                      controller.onMapReady();
                    },
                    onPositionChanged: (camera, hasGesture) {
                      if (hasGesture) {
                        controller.onMapMoved(camera.center);
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: MapConstants.tileUrl,
                      userAgentPackageName: MapConstants.userAgent,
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
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 52),
                      child: Icon(
                        Icons.location_on,
                        size: 52,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.04,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        MapRoundButton(
                          icon: Icons.arrow_back,
                          onTap: () {
                            Navigator.pop(context);
                          },
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colors.bgSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              'Move the map to pin your venue',
                              style: AppTextStyles.titleSmall(),
                            ),
                          ),
                        ),
                      ],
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
                      Obx(
                        () => MapRoundButton(
                          icon: Icons.my_location,
                          isBusy: controller.isLocating.value,
                          onTap: () {
                            controller.goToMyLocation();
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
                padding: EdgeInsets.fromLTRB(sw * 0.05, 16, sw * 0.05, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Venue location', style: AppTextStyles.h3()),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: colors.primaryInk,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Obx(
                            () => Text(
                              controller.addressText(),
                              style: AppTextStyles.bodyMedium(
                                color: controller.isFindingAddress.value
                                    ? colors.textMuted
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ActionButton(
                      label: 'Confirm Location',
                      height: 52,
                      bgColor: colors.primary,
                      borderColor: colors.primary,
                      textColor: colors.textOnPrimary,
                      onTap: () {
                        final Map<String, dynamic>? result =
                            controller.confirmedLocation();
                        if (result != null) {
                          Navigator.pop(context, result);
                        }
                      },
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
