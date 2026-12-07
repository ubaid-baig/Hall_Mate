import 'package:get/get.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';
import 'package:hall_mate/controller/shared/nav_controller.dart';
import 'package:image_picker/image_picker.dart';

class ProfileController extends GetxController {
  final AuthController auth = Get.find<AuthController>();

  // The logged-in customer (from the login)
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

  String role() {
    return auth.userRole();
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

  void openBookingsTab() {
    Get.find<NavController>().changeIndex(2);
  }

  void logOut() {
    auth.logOut();
  }
}
