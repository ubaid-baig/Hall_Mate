import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/controller/shared/app_data_controller.dart';
import 'package:hall_mate/controller/shared/nav_controller.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/controller/user/venue/favourite_controller.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/auth/login_screen.dart';
import 'package:hall_mate/view/manager/manager_nav_bar.dart';
import 'package:hall_mate/view/manager/venue/venue_form_screen.dart';
import 'package:hall_mate/view/user/nav_bar_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  final ApiController api = ApiController();
  final AppDataController data = Get.find<AppDataController>();

  @override
  void onReady() {
    splashLoader();
    super.onReady();
  }

  RxBool isCheck = false.obs;
  RxBool isObscure = true.obs;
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
  TextEditingController phoneController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  // The account that is logged in now (filled from the server's answer)
  Map<String, String> currentUser = {};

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
  }

  // Loads this person's data from the server, then opens the right home
  Future<void> openHome() async {
    await data.loadAll(isManager());

    if (isManager()) {
      Get.find<ManagerNavController>().changeIndex(0);
      Get.offAll(() => const ManagerNavBar());
    } else {
      Get.find<FavouriteController>().loadSaved();
      Get.find<NavController>().changeIndex(0);
      Get.offAll(() => const NavBarWidget());
    }
  }

  // Splash: wait 3 seconds. If "Keep me logged in" was ticked last time,
  // ask the server who the saved token belongs to, else open Login.
  Future<void> splashLoader() async {
    await Future.delayed(const Duration(seconds: 3));
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool keepLoggedIn = prefs.getBool('keepLoggedIn') ?? false;

    if (keepLoggedIn) {
      await authMe();
    } else {
      await api.removeToken();
      Get.offAll(() => const LoginScreen());
    }
  }

  Future<void> authMe() async {
    var response = await api.get(url: ApiConstants.meApi, isToken: true);
    if (response.$1 == 200) {
      var meResponse = ApiController.readJson(response.$2);
      saveUser(meResponse['user']);
      await openHome();
    } else {
      Get.offAll(() => const LoginScreen());
    }
  }

  Future<void> logIn() async {
    final String email = loginEmailController.text.trim();
    final String password = loginPasswordController.text;

    if (email.isEmpty || password.isEmpty) {
      Get.snackbar('Missing details', 'Please enter your email and password');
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
      loginPasswordController.clear();
      await openHome();
      Get.snackbar('Welcome', firstName());
    } else {
      Get.snackbar('Login failed', '${logInResponse['message']}');
    }
    isLoading.value = false;
  }

  Future<void> signUp() async {
    final String name = nameController.text.trim();
    final String email = emailController.text.trim().toLowerCase();
    final String phone = phoneController.text.trim();
    final String password = passwordController.text;
    final String venueName = venueNameController.text.trim();

    if (name.isEmpty || email.isEmpty || phone.isEmpty) {
      Get.snackbar('Missing details', 'Please fill in every field');
      return;
    }
    if (!email.contains('@')) {
      Get.snackbar('Email', 'Please enter a valid email');
      return;
    }
    if (password.length < 8) {
      Get.snackbar('Password', 'Use at least 8 characters');
      return;
    }
    if (isVenueManager.value && venueName.isEmpty) {
      Get.snackbar('Venue name', 'Please enter the name of your venue');
      return;
    }
    if (isLoading.value) {
      return;
    }

    isLoading.value = true;
    var response = await api.post(
      url: ApiConstants.signUpApi,
      body: {
        'name': name,
        'email': email,
        'phone': phone,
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

      nameController.clear();
      emailController.clear();
      phoneController.clear();
      passwordController.clear();
      venueNameController.clear();

      if (isManager()) {
        // Step 1 of the setup: the venue details form
        await data.loadAll(true);
        Get.offAll(() => const VenueFormScreen(isSetup: true));
      } else {
        await openHome();
        Get.snackbar('Welcome', 'Your account is ready');
      }
    } else {
      Get.snackbar('Sign up failed', '${signUpResponse['message']}');
    }
    isLoading.value = false;
  }

  Future<void> logOut() async {
    data.clearAll();
    await api.removeToken();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('keepLoggedIn');
    currentUser = {};
    isCheck.value = false;
    Get.offAll(() => const LoginScreen());
  }
}
