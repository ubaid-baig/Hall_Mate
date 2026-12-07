import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/controller/shared/counter_offer_controller.dart';
import 'package:hall_mate/model/offer_model.dart';
import 'package:hall_mate/widgets/common/action_button.dart';

// "Make a counter offer" bottom sheet.
// The customer opens it from Booking detail, the manager from Request detail.
class CounterOfferSheet extends StatelessWidget {
  final BookingModel booking;
  final bool isManager; // true = the manager is sending the offer
  // Offer jaane ke baad server ki nayi booking yahan jaati hai
  final void Function(BookingModel updated) onSent;

  const CounterOfferSheet({
    super.key,
    required this.booking,
    required this.isManager,
    required this.onSent,
  });

  // Opens the sheet. The price field starts with their latest offer.
  static void show(
    BuildContext context,
    BookingModel booking,
    bool isManager,
    void Function(BookingModel updated) onSent,
  ) {
    final CounterOfferController controller = Get.put(CounterOfferController());
    controller.start(booking);

    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return CounterOfferSheet(
          booking: booking,
          isManager: isManager,
          onSent: onSent,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);
    final CounterOfferController controller = Get.find<CounterOfferController>();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Small drag handle on top ──
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text('Make a counter offer', style: AppTextStyles.h2()),
            const SizedBox(height: 4),
            Text(
              controller.theirOfferText(booking),
              style: AppTextStyles.bodyMedium(color: colors.textSecondary),
            ),
            const SizedBox(height: 18),

            // ── Price field ──
            Text('Your price for the event', style: AppTextStyles.titleSmall()),
            const SizedBox(height: 8),
            TextField(
              controller: controller.priceController,
              keyboardType: TextInputType.number,
              onChanged: (text) {
                controller.updatePrice(text);
              },
              style: AppTextStyles.bodyLarge(),
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.bgSurface,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                prefixIcon: Icon(
                  Icons.sell_outlined,
                  size: 20,
                  color: colors.textSecondary,
                ),
                hintText: 'Total rent in rupees',
                hintStyle: AppTextStyles.bodyLarge(color: colors.textMuted),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colors.primaryBorder, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── How it compares, and the advance ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colors.bgSubtle,
                borderRadius: BorderRadius.circular(12),
              ),
              // Obx: both lines change while you type
              child: Obx(
                () => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.compareText(booking),
                      style: AppTextStyles.titleSmall(
                        color: colors.accentStrongInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.advanceText(),
                      style: AppTextStyles.bodySmall(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Buttons ──
            Row(
              children: [
                SizedBox(
                  width: sw * 0.3,
                  child: ActionButton(
                    label: 'Cancel',
                    bgColor: colors.bgSurface,
                    borderColor: colors.borderStrong,
                    textColor: colors.textPrimary,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ActionButton(
                    label: 'Send counter offer',
                    icon: Icons.send_outlined,
                    bgColor: colors.primary,
                    borderColor: colors.primary,
                    textColor: colors.textOnPrimary,
                    // Sends the offer to the server, then closes the sheet
                    onTap: () async {
                      final BookingModel? updated = await controller.send(booking);
                      if (updated != null && context.mounted) {
                        Navigator.pop(context);
                        onSent(updated); // detail screen nayi booking dikhaye
                        Get.snackbar(
                          'Counter offer sent',
                          isManager
                              ? 'The customer can see your new price now'
                              : 'The venue can see your new price now',
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
