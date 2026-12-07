import 'package:flutter/material.dart';
import 'package:hall_mate/constants/app_colors.dart';

class MapRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isBusy;

  const MapRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return GestureDetector(
      onTap: isBusy ? null : onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: colors.bgSurface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: isBusy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.primaryInk,
                  ),
                )
              : Icon(icon, size: 22, color: colors.textPrimary),
        ),
      ),
    );
  }
}
