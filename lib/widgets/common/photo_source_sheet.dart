import 'package:flutter/material.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:image_picker/image_picker.dart';

class PhotoSourceSheet {
  static void show(BuildContext context, void Function(ImageSource source) onPick) {
    final colors = AppColors.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Profile photo', style: AppTextStyles.h3()),
                const SizedBox(height: 14),
                _option(
                  colors,
                  Icons.photo_camera_outlined,
                  'Take a photo',
                  () {
                    Navigator.pop(sheetContext);
                    onPick(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 10),
                _option(
                  colors,
                  Icons.photo_library_outlined,
                  'Choose from gallery',
                  () {
                    Navigator.pop(sheetContext);
                    onPick(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _option(
    AppColors colors,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: colors.primaryInk),
            ),
            const SizedBox(width: 12),
            Text(label, style: AppTextStyles.titleSmall()),
          ],
        ),
      ),
    );
  }
}
