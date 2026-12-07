import 'package:get/get.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';
import 'package:image_picker/image_picker.dart';

// The manager's own profile (the customer has a different one).
class ManagerProfileController extends GetxController {
  final AuthController auth = Get.find<AuthController>();

  String name() {
    return auth.userName();
  }

  String initials() {
    return auth.userInitials();
  }

  String email() {
    return auth.userEmail();
  }

  String phone() {
    return auth.userPhone();
  }

  String photoLink() {
    return auth.photoLink();
  }

  bool isUploading() {
    return auth.isPhotoUploading.value;
  }

  void changePhoto(ImageSource source) {
    auth.changePhoto(source);
  }

  void openVenueTab() {
    Get.find<ManagerNavController>().changeIndex(2);
  }

  void logOut() {
    auth.logOut();
  }
}
