import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/controller/manager/manager_notifications_controller.dart';
import 'package:hall_mate/model/notification_model.dart';
import 'package:hall_mate/widgets/common/notification_tile.dart';

// Manager notifications. Opens from the bell on the Dashboard.
// It is the same screen as the customer's, filled with the manager's list.
class ManagerNotificationsScreen extends StatelessWidget {
  const ManagerNotificationsScreen({super.key});

  // One section: a small title (TODAY ...) and one white card with its rows.
  Widget _buildSection(
    AppColors colors,
    ManagerNotificationsController controller,
    String title,
    List<NotificationModel> items,
  ) {
    // An empty group is not shown at all
    if (items.isEmpty) {
      return const SizedBox();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: AppTextStyles.labelSmall(color: colors.textMuted),
          ),
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.bgSurface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            // API: one row for every notification of that day
            children: items.map((item) {
              // Tap: marks it read and opens its screen
              return GestureDetector(
                onTap: () {
                  controller.openNotification(item);
                },
                child: NotificationTile(
                  iconType: item.iconType,
                  title: item.title,
                  message: item.message,
                  time: item.time,
                  isUnread: item.isUnread,
                  // no line under the last row
                  showDivider: item != items.last,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);
    final ManagerNotificationsController controller = Get.put(
      ManagerNotificationsController(),
    );

    return Scaffold(
      // White, so the status bar area matches the white top bar.
      backgroundColor: colors.bgSurface,
      body: SafeArea(
        child: Column(
          children: [
            // ════════ TOP BAR ════════
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.05,
                vertical: 12,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Icon(
                      Icons.arrow_back,
                      size: 24,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Notifications', style: AppTextStyles.h3()),
                        const SizedBox(height: 2),
                        // Obx: the number goes down when notifications are read
                        Obx(
                          () => Text(
                            controller.unreadText(),
                            style: AppTextStyles.caption(color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    // Mark all as read
                    onTap: () {
                      controller.markAllRead();
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.bgSurface,
                        border: Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.check,
                        size: 22,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            // ════════ LIST (this part scrolls up and down) ════════
            Expanded(
              child: Container(
                width: double.infinity,
                color: colors.bgScreen,
                child: SingleChildScrollView(
                  // Neeche pohanchne par agla page
                  controller: controller.scrollController,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: sw * 0.05,
                      right: sw * 0.05,
                      bottom: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Obx: list API se aati hai, dots read hone par badalte hain
                        Obx(
                          () => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (controller.isLoading.value &&
                                  controller.notifications.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(child: CircularProgressIndicator()),
                                ),
                              _buildSection(
                                colors,
                                controller,
                                'TODAY',
                                controller.group('TODAY'),
                              ),
                              _buildSection(
                                colors,
                                controller,
                                'YESTERDAY',
                                controller.group('YESTERDAY'),
                              ),
                              _buildSection(
                                colors,
                                controller,
                                'EARLIER',
                                controller.group('EARLIER'),
                              ),
                              // Agla page aa raha hai
                              if (controller.isLoading.value &&
                                  controller.notifications.isNotEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Center(child: CircularProgressIndicator()),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
