import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';

// Forgot password, step 2 of 2: the 6-digit code and the new password
class ResetPasswordScreen extends StatelessWidget {
  ResetPasswordScreen({super.key});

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
                          Icons.lock_outline_rounded,
                          size: 26,
                          color: colors.primaryInk,
                        ),
                      ),
                      SizedBox(height: sh * 0.02),

                      Text('Check your email', style: AppTextStyles.h2()),
                      SizedBox(height: sh * 0.008),
                      Text(
                        'We sent a 6-digit code to ${controller.maskedEmail()}. '
                            'Enter it below, then choose a new password.',
                        style: AppTextStyles.bodyMedium(
                          color: colors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Get.back();
                        },
                        child: Text(
                          'Wrong email? Change it',
                          style: AppTextStyles.titleSmall(
                            color: colors.primaryInk,
                          ),
                        ),
                      ),
                      SizedBox(height: sh * 0.01),

                      // ── The 6 boxes, made with a for-in loop ──
                      // index goes 0, 1, 2, 3, 4, 5. Box number index uses
                      // codeControllers[index] and codeFocusNodes[index]
                      Row(
                        children: [
                          for (int index in controller.boxNumbers)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: index == 5 ? 0 : 8,
                                ),
                                child: TextField(
                                  controller: controller.codeControllers[index],
                                  focusNode: controller.codeFocusNodes[index],
                                  autofocus: index == 0,
                                  onChanged: (text) {
                                    controller.onCodeChanged(index, text);
                                  },
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  maxLength: 1,
                                  style: AppTextStyles.h3(),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    filled: true,
                                    fillColor: colors.bgScreen,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: colors.borderStrong,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: colors.primaryBorder,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: sh * 0.012),

                      // ── Test code (only while there is no email service) ──
                      // Obx: a new code comes after "Resend code"
                      Obx(() {
                        if (controller.testCode.value.isEmpty) {
                          return const SizedBox();
                        }
                        return Container(
                          width: double.infinity,
                          margin: EdgeInsets.only(bottom: sh * 0.012),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Test mode (no email service yet). Your code is ${controller.testCode.value}',
                            style: AppTextStyles.bodySmall(
                              color: colors.accentInk,
                            ),
                          ),
                        );
                      }),

                      // ── The real timer ──
                      // Obx: rebuilds every second while secondsLeft goes down
                      Obx(() {
                        if (controller.secondsLeft.value > 0) {
                          return RichText(
                            text: TextSpan(
                              style: AppTextStyles.bodySmall(
                                color: colors.textMuted,
                              ),
                              children: [
                                const TextSpan(text: 'Didn\'t get it? '),
                                TextSpan(
                                  text: 'Resend in ${controller.timerText()}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return Row(
                          children: [
                            Text(
                              'Didn\'t get it?',
                              style: AppTextStyles.bodySmall(
                                color: colors.textMuted,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                controller.resendCode();
                              },
                              child: Text(
                                'Resend code',
                                style: AppTextStyles.titleSmall(
                                  color: colors.primaryInk,
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                      SizedBox(height: sh * 0.025),

                      Text('New password', style: AppTextStyles.titleSmall()),
                      SizedBox(height: sh * 0.01),
                      Obx(
                            () => TextField(
                          controller: controller.newPasswordController,
                          focusNode: controller.newPasswordFocus,
                          textInputAction: TextInputAction.next,
                          // Next on the keyboard = go to Confirm password
                          // (without this, Next stops on the eye button)
                          onSubmitted: (text) {
                            controller.confirmPasswordFocus.requestFocus();
                          },
                          obscureText: controller.isResetObscure.value,
                          style: AppTextStyles.bodyLarge(),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: colors.bgScreen,
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              size: 20,
                              color: colors.textMuted,
                            ),
                            suffixIcon: IconButton(
                              onPressed: controller.toggleResetObscure,
                              icon: Icon(
                                controller.isResetObscure.value
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: colors.textMuted,
                              ),
                            ),
                            hintText: 'At least 8 characters',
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
                      ),
                      SizedBox(height: sh * 0.02),

                      Text(
                        'Confirm password',
                        style: AppTextStyles.titleSmall(),
                      ),
                      SizedBox(height: sh * 0.01),
                      Obx(
                            () => TextField(
                          controller: controller.confirmPasswordController,
                          focusNode: controller.confirmPasswordFocus,
                          textInputAction: TextInputAction.done,
                          // Done on the keyboard = tap on "Reset password"
                          onSubmitted: (text) {
                            controller.resetPassword();
                          },
                          obscureText: controller.isResetObscure.value,
                          style: AppTextStyles.bodyLarge(),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: colors.bgScreen,
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              size: 20,
                              color: colors.textMuted,
                            ),
                            hintText: 'Repeat your new password',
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
                    controller.resetPassword();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.textOnPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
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
                      'Reset password',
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