import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/auth/forgot_password_screen.dart';
import 'package:hall_mate/view/auth/login_screen.dart';
import 'package:hall_mate/view/auth/reset_password_screen.dart';
import 'package:hall_mate/view/auth/sign_up_screen.dart';
import 'package:hall_mate/view/manager/manager_nav_bar.dart';
import 'package:hall_mate/view/manager/venue/venue_form_screen.dart';
import 'package:hall_mate/view/user/nav_bar_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  final ApiController api = ApiController();

  @override
  void onInit() {
    // The 6 code boxes of Forgot password: one text controller and one focus node each
    for (int number in boxNumbers) {
      codeControllers.add(TextEditingController());
      codeFocusNodes.add(FocusNode());
    }
    super.onInit();
  }

  @override
  void onReady() {
    splashLoader();
    super.onReady();
  }

  RxBool isCheck = false.obs;
  RxBool isObscure = true.obs; // the eye on the Login password
  RxBool isSignUpObscure = true.obs; // the eye on the Sign up password
  RxBool isVenueManager = false.obs;
  RxBool isLoading = false.obs;
  RxString selectedVenueType = 'Banquet'.obs;

  // ── Login fields ──
  TextEditingController loginEmailController = TextEditingController();
  TextEditingController loginPasswordController = TextEditingController();

  // ── Sign up fields ──
  TextEditingController venueNameController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController(); // only the 10 digits after +92
  TextEditingController passwordController = TextEditingController();

  // ── Forgot password fields (2 screens: the email, then the code + new password) ──
  TextEditingController forgotEmailController = TextEditingController();
  TextEditingController newPasswordController = TextEditingController();
  TextEditingController confirmPasswordController = TextEditingController();
  FocusNode newPasswordFocus = FocusNode();
  FocusNode confirmPasswordFocus = FocusNode();
  RxBool isResetObscure = true.obs; // the eye on New password / Confirm password

  List<int> boxNumbers = [0, 1, 2, 3, 4, 5];
  List<TextEditingController> codeControllers = [];
  List<FocusNode> codeFocusNodes = [];

  String sentToEmail = ''; // the email the code was sent to
  RxString testCode = ''.obs; // the code while there is no email service ('' = none)
  RxInt secondsLeft = 0.obs; // "Resend in 0:42": 60 down to 0
  Timer? resendTimer;

  // The account that is logged in now (filled from the server's answer)
  Map<String, String> currentUser = {};

  RxString photoUrl = ''.obs;
  RxBool isPhotoUploading = false.obs;

  String photoLink() {
    if (photoUrl.value.isEmpty) {
      return '';
    }
    return ApiConstants.fileUrl(photoUrl.value);
  }

  Future<void> changePhoto(ImageSource source) async {
    if (isPhotoUploading.value) return;
    ImagePicker picker = ImagePicker();
    XFile? image = await picker.pickImage(
      source: source,
      maxWidth: 900,
      imageQuality: 85,
    );
    if (image == null) return;

    isPhotoUploading.value = true;
    var response = await api.upload(
      url: ApiConstants.mePhotoApi,
      fieldName: 'photo',
      filePaths: [image.path],
    );
    isPhotoUploading.value = false;

    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      saveUser(json['user']);
      Get.snackbar('Profile photo', 'Your new photo is saved');
    } else {
      Get.snackbar('Photo not saved', '${json['message']}');
    }
  }

  bool isManager() {
    return currentUser['role'] == 'Venue manager';
  }

  String userName() {
    return currentUser['name'] ?? '';
  }

  String firstName() {
    return userName().split(' ').first;
  }

  String userInitials() {
    return AppFormat.initials(userName());
  }

  String userEmail() {
    return currentUser['email'] ?? '';
  }

  String userPhone() {
    return currentUser['phone'] ?? '';
  }

  String userRole() {
    return currentUser['role'] ?? '';
  }

  // The venue of the logged-in manager ('' for a customer)
  String venueId() {
    return currentUser['venueId'] ?? '';
  }

  void toggleObscure() {
    isObscure.value = !isObscure.value;
  }

  void toggleSignUpObscure() {
    isSignUpObscure.value = !isSignUpObscure.value;
  }

  void toggleResetObscure() {
    isResetObscure.value = !isResetObscure.value;
  }

  void selectCustomer() {
    isVenueManager.value = false;
  }

  void selectVenueManager() {
    isVenueManager.value = true;
  }

  void selectVenueType(String type) {
    selectedVenueType.value = type;
  }

  void rememberMe() {
    isCheck.value = !isCheck.value;
  }

  // ── When the fields are cleared (like real apps) ──
  // Login -> Sign up -> back:   login fields stay (the user only went back)
  // Login -> Forgot password:   email goes with the user, password is cleared
  // Wrong password:             email stays, password is cleared
  // Login or sign up done:      everything is cleared
  // Sign up opened:             always an empty form

  void clearLoginFields() {
    loginEmailController.clear();
    loginPasswordController.clear();
    isObscure.value = true;
  }

  void clearSignUpFields() {
    venueNameController.clear();
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    passwordController.clear();
    isVenueManager.value = false;
    selectedVenueType.value = 'Banquet';
    isSignUpObscure.value = true;
  }

  // "Create an account" on Login
  void openSignUp() {
    clearSignUpFields();
    Get.to(() => SignUpScreen());
  }

  // "Forgot password?" on Login. The email goes with the user, the password is cleared.
  // The forgot fields start fresh every time.
  void openForgotPassword() {
    clearForgotFields();
    forgotEmailController.text = loginEmailController.text.trim();
    loginPasswordController.clear();
    isObscure.value = true;
    Get.to(() => ForgotPasswordScreen());
  }

  void clearForgotFields() {
    forgotEmailController.clear();
    newPasswordController.clear();
    confirmPasswordController.clear();
    clearCodeBoxes();
    sentToEmail = '';
    testCode.value = '';
    resendTimer?.cancel();
    secondsLeft.value = 0;
    isResetObscure.value = true;
  }

  // The user the server sent back -> currentUser
  void saveUser(Map<String, dynamic> user) {
    currentUser = {
      'id': '${user['id']}',
      'name': '${user['name']}',
      'email': '${user['email']}',
      'phone': '${user['phone']}',
      'role': user['role'] == 'manager' ? 'Venue manager' : 'Customer',
      'venueId': '${user['venueId'] ?? ''}',
    };
    photoUrl.value = '${user['photoUrl'] ?? ''}';
  }

  // Login ke baad seedha home. Data har screen khud API se laati hai.
  // Each nav bar makes its own nav controller, so it always starts on tab 0.
  void openHome() {
    if (isManager()) {
      Get.offAll(() => ManagerNavBar());
    } else {
      Get.offAll(() => NavBarWidget());
    }
  }

  Future<void> splashLoader() async {
    final List<bool> results = await Future.wait([
      checkLogin(),
      Future.delayed(const Duration(milliseconds: 1500), () => false),
    ]);

    if (results[0]) {
      openHome();
    } else {
      Get.offAll(() => LoginScreen());
    }
  }

  Future<bool> checkLogin() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool keepLoggedIn = prefs.getBool('keepLoggedIn') ?? false;

    if (!keepLoggedIn) {
      await api.removeToken();
      return false;
    }
    return await authMe();
  }

  // GET /api/auth/me with the saved token.
  // 200 = the token is still good -> home. Anything else -> Login.
  Future<bool> authMe() async {
    var response = await api.get(url: ApiConstants.meApi, isToken: true);
    if (response.$1 == 200) {
      var meResponse = ApiController.readJson(response.$2);
      saveUser(meResponse['user']);
      return true;
    }
    return false;
  }

  // Runs from the "Log in" button and from Done on the keyboard
  Future<void> logIn() async {
    final String email = loginEmailController.text.trim();
    final String password = loginPasswordController.text;

    if (email.isEmpty || password.isEmpty) {
      Get.snackbar('Missing details', 'Please enter your email and password');
      return;
    }
    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Email', 'Please enter a valid email, like you@example.com');
      return;
    }
    if (isLoading.value) {
      return;
    }

    isLoading.value = true;
    var response = await api.post(
      url: ApiConstants.logInApi,
      body: {'email': email, 'password': password},
    );
    var logInResponse = ApiController.readJson(response.$2);

    if (response.$1 == 200) {
      await api.saveToken(token: logInResponse['token']);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('keepLoggedIn', isCheck.value);

      saveUser(logInResponse['user']);
      clearLoginFields();
      openHome();
      Get.snackbar('Welcome', firstName());
    } else {
      // 401 = wrong email or password: keep the email, clear the password
      if (response.$1 == 401) {
        loginPasswordController.clear();
      }
      Get.snackbar('Login failed', '${logInResponse['message']}');
    }
    isLoading.value = false;
  }

  // Runs from the "Create account" button and from Done on the keyboard
  Future<void> signUp() async {
    final String name = nameController.text.trim();
    final String email = emailController.text.trim().toLowerCase();
    final String phone = phoneController.text.trim();
    final String password = passwordController.text;
    final String venueName = venueNameController.text.trim();

    if (isVenueManager.value && venueName.isEmpty) {
      Get.snackbar('Venue name', 'Please enter the name of your venue');
      return;
    }
    if (name.isEmpty) {
      Get.snackbar('Full name', 'Please enter your full name');
      return;
    }
    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Email', 'Please enter a valid email, like you@example.com');
      return;
    }
    // +92 is fixed on the screen. The user types 10 digits that start with 3.
    if (phone.length != 10 || !phone.startsWith('3') || int.tryParse(phone) == null) {
      Get.snackbar('Phone number', 'Type the 10 digits after +92, like 3001234567');
      return;
    }
    if (password.length < 8) {
      Get.snackbar('Password', 'Use at least 8 characters');
      return;
    }
    if (isLoading.value) {
      return;
    }

    // 3001234567 -> +92 300 1234567
    final String fullPhone = '+92 ${phone.substring(0, 3)} ${phone.substring(3)}';

    isLoading.value = true;
    var response = await api.post(
      url: ApiConstants.signUpApi,
      body: {
        'name': name,
        'email': email,
        'phone': fullPhone,
        'password': password,
        'role': isVenueManager.value ? 'manager' : 'customer',
        'venueName': venueName,
        'venueType': selectedVenueType.value,
      },
    );
    var signUpResponse = ApiController.readJson(response.$2);

    if (response.$1 == 201) {
      await api.saveToken(token: signUpResponse['token']);
      saveUser(signUpResponse['user']);
      clearSignUpFields();
      clearLoginFields(); // anything typed on Login before is not needed now

      if (isManager()) {
        // Step 1 of the setup: the venue details form
        Get.offAll(() => const VenueFormScreen(isSetup: true));
      } else {
        openHome();
        Get.snackbar('Welcome', 'Your account is ready');
      }
    } else {
      Get.snackbar('Sign up failed', '${signUpResponse['message']}');
    }
    isLoading.value = false;
  }

  // ════════ Forgot password, step 1: the email ════════

  // "Send code" button and Done on the keyboard
  Future<void> submitEmail() async {
    final String email = forgotEmailController.text.trim().toLowerCase();

    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Email', 'Please enter the email of your Hall Mate account');
      return;
    }

    // Came back from step 2 with the same email? The last code still works.
    if (email == sentToEmail && secondsLeft.value > 0) {
      Get.to(() => ResetPasswordScreen());
      return;
    }

    if (await sendCode(email)) {
      Get.to(() => ResetPasswordScreen());
    }
  }

  // POST /api/auth/forgot-password. true = the server made a code.
  Future<bool> sendCode(String email) async {
    if (isLoading.value) {
      return false;
    }

    isLoading.value = true;
    var response = await api.post(
      url: ApiConstants.forgotPasswordApi,
      body: {'email': email},
    );
    isLoading.value = false;
    var json = ApiController.readJson(response.$2);

    if (response.$1 != 200) {
      Get.snackbar('Code not sent', '${json['message']}');
      return false;
    }

    sentToEmail = email;
    clearCodeBoxes();
    startTimer();

    // devCode only comes while the server has no email service.
    // It is shown under the 6 boxes, so it stays on the screen.
    if (json['devCode'] != null) {
      testCode.value = '${json['devCode']}';
      Get.snackbar('Test mode', 'No email service yet. The code is shown under the boxes');
    } else {
      testCode.value = '';
      Get.snackbar('Code sent', 'Check the inbox of ${maskedEmail()}');
    }
    return true;
  }

  // ubaid.baig@gmail.com -> ub•••@gmail.com
  String maskedEmail() {
    final List<String> parts = sentToEmail.split('@');
    if (parts.length != 2) {
      return sentToEmail;
    }
    final String name = parts[0];
    final String shown = name.length <= 2 ? name.substring(0, 1) : name.substring(0, 2);
    return '$shown•••@${parts[1]}';
  }

  void startTimer() {
    secondsLeft.value = 60;
    resendTimer?.cancel();
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      secondsLeft.value = secondsLeft.value - 1;
      if (secondsLeft.value == 0) {
        timer.cancel();
      }
    });
  }

  // 42 -> "0:42", 60 -> "1:00"
  String timerText() {
    final int minutes = secondsLeft.value ~/ 60;
    final int seconds = secondsLeft.value % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  // "Resend code" (it only shows when the timer reaches 0)
  Future<void> resendCode() async {
    if (secondsLeft.value > 0) {
      return;
    }
    await sendCode(sentToEmail);
  }

  // ════════ Forgot password, step 2: the 6 boxes and the new password ════════

  // Runs every time the text of box number [index] changes
  void onCodeChanged(int index, String text) {
    if (text.isNotEmpty) {
      if (index < 5) {
        codeFocusNodes[index + 1].requestFocus(); // digit typed -> next box
      } else {
        newPasswordFocus.requestFocus(); // last box -> New password
      }
    } else if (index > 0) {
      codeFocusNodes[index - 1].requestFocus(); // digit deleted -> box before
    }
  }

  void clearCodeBoxes() {
    for (var box in codeControllers) {
      box.clear();
    }
  }

  // The 6 boxes joined together: "4", "8", "1" ... -> "481..."
  String typedCode() {
    String code = '';
    for (var box in codeControllers) {
      code = code + box.text;
    }
    return code;
  }

  // POST /api/auth/reset-password. "Reset password" button and Done on the keyboard.
  Future<void> resetPassword() async {
    final String code = typedCode();
    final String newPassword = newPasswordController.text;

    if (code.length != 6 || int.tryParse(code) == null) {
      Get.snackbar('Code', 'Please enter the 6-digit code');
      return;
    }
    if (newPassword.length < 8) {
      Get.snackbar('New password', 'Use at least 8 characters');
      return;
    }
    if (confirmPasswordController.text != newPassword) {
      Get.snackbar('Confirm password', 'The two passwords are not the same');
      return;
    }
    if (isLoading.value) {
      return;
    }

    isLoading.value = true;
    var response = await api.post(
      url: ApiConstants.resetPasswordApi,
      body: {'email': sentToEmail, 'code': code, 'newPassword': newPassword},
    );
    isLoading.value = false;
    var json = ApiController.readJson(response.$2);

    if (response.$1 == 200) {
      // Back on Login the email is already there, only the new password is typed
      loginEmailController.text = sentToEmail;
      loginPasswordController.clear();
      clearForgotFields();
      Get.offAll(() => LoginScreen());
      Get.snackbar('Password changed', 'Log in with your new password');
    } else {
      Get.snackbar('Not changed', '${json['message']}');
    }
  }

  Future<void> logOut() async {
    await api.removeToken();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('keepLoggedIn');
    currentUser = {};
    photoUrl.value = '';
    isCheck.value = false;
    clearLoginFields();
    Get.offAll(() => LoginScreen());
  }
}