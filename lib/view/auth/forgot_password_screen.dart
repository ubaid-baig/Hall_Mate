import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';

// Forgot password, step 1 of 2: the email the code is sent to
class ForgotPasswordScreen extends StatelessWidget {
  ForgotPasswordScreen({super.key});

  // Made once in main.dart. This screen only finds it.
  final AuthController controller = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery.of(context).size.height;
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.bgSurface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.05,
                vertical: sh * 0.018,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Get.back();
                    },
                    child: Icon(
                      Icons.arrow_back,
                      size: 24,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('Forgot password', style: AppTextStyles.titleLarge()),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: sw * 0.05,
                    right: sw * 0.05,
                    top: sh * 0.03,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.mail_outline_rounded,
                          size: 26,
                          color: colors.primaryInk,
                        ),
                      ),
                      SizedBox(height: sh * 0.02),

                      Text('Reset your password', style: AppTextStyles.h2()),
                      SizedBox(height: sh * 0.008),
                      Text(
                        'Enter the email of your Hall Mate account. We\'ll send a 6-digit code to it.',
                        style: AppTextStyles.bodyMedium(
                          color: colors.textSecondary,
                        ),
                      ),
                      SizedBox(height: sh * 0.025),

                      Text('Email', style: AppTextStyles.titleSmall()),
                      SizedBox(height: sh * 0.01),
                      TextField(
                        controller: controller.forgotEmailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        // Done on the keyboard = tap on "Send code"
                        onSubmitted: (text) {
                          controller.submitEmail();
                        },
                        style: AppTextStyles.bodyLarge(),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: colors.bgScreen,
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            size: 20,
                            color: colors.textMuted,
                          ),
                          hintText: 'you@example.com',
                          hintStyle: AppTextStyles.bodyLarge(
                            color: colors.textMuted,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: colors.borderStrong,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: colors.primaryBorder,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: sh * 0.02),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.only(
                left: sw * 0.05,
                right: sw * 0.05,
                top: sh * 0.01,
                bottom: sh * 0.03,
              ),
              child: SizedBox(
                width: double.infinity,
                height: (sh * 0.065).clamp(48.0, 58.0),
                child: ElevatedButton(
                  onPressed: () {
                    controller.submitEmail();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.textOnPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  // Obx: loader while the server makes the code
                  child: Obx(
                        () => controller.isLoading.value
                        ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colors.textOnPrimary,
                      ),
                    )
                        : Text(
                      'Send code',
                      style: AppTextStyles.labelButton(
                        color: colors.textOnPrimary,
                      ),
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