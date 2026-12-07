import 'package:flutter/material.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';

class ProfileAvatar extends StatelessWidget {
  final String photoLink;
  final String initials;
  final bool isUploading;
  final VoidCallback onTap;
  final double radius;
  final Color circleColor;
  final Color initialsColor;

  const ProfileAvatar({
    super.key,
    required this.photoLink,
    required this.initials,
    required this.isUploading,
    required this.onTap,
    required this.circleColor,
    required this.initialsColor,
    this.radius = 40,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bool hasPhoto = photoLink.isNotEmpty;

    return GestureDetector(
      onTap: isUploading ? null : onTap,
      child: SizedBox(
        width: radius * 2 + 6,
        height: radius * 2 + 6,
        child: Stack(
          children: [
            Center(
              child: CircleAvatar(
                radius: radius,
                backgroundColor: circleColor,
                backgroundImage: hasPhoto
                    ? NetworkImage(
                        photoLink,
                        headers: {'ngrok-skip-browser-warning': 'true'},
                      )
                    : null,
                onBackgroundImageError: hasPhoto ? (error, stackTrace) {} : null,
                child: hasPhoto
                    ? null
                    : Text(
                        initials,
                        style: AppTextStyles.titleLarge(color: initialsColor),
                      ),
              ),
            ),
            if (isUploading)
              Center(
                child: Container(
                  width: radius * 2,
                  height: radius * 2,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.bgSurface, width: 2),
                ),
                child: Icon(
                  Icons.photo_camera,
                  size: 15,
                  color: colors.textOnPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
