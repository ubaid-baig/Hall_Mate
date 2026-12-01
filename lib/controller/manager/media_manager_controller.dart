import 'package:get/get.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/controller/shared/app_data_controller.dart';
import 'package:hall_mate/controller/shared/auth_controller.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/view/manager/manager_nav_bar.dart';
import 'package:image_picker/image_picker.dart';

// Photos & videos of the manager's venue.
// Every change is sent to the server, so customers see the new
// photos in Search, Venue detail and the Media gallery.
class MediaManagerController extends GetxController {
  final AppDataController data = Get.find<AppDataController>();
  final AuthController auth = Get.find<AuthController>();

  RxBool isUploading = false.obs;

  VenueModel venue() {
    return data.venueById(auth.venueId());
  }

  // The grid has 3 tiles in a row. This cuts the list into rows of 3.
  List<List<MediaModel>> rows() {
    final List<MediaModel> all = venue().media;
    List<List<MediaModel>> result = [];
    for (int i = 0; i < all.length; i = i + 3) {
      final int end = i + 3 < all.length ? i + 3 : all.length;
      result.add(all.sublist(i, end));
    }
    return result;
  }

  // The cover is the first photo
  bool isCover(MediaModel item) {
    return venue().cover() == item;
  }

  // Sends the picked files to the server
  Future<void> upload(List<String> filePaths, String doneText) async {
    if (isUploading.value) {
      Get.snackbar('Please wait', 'The last upload is still going');
      return;
    }

    isUploading.value = true;
    Get.snackbar('Uploading', 'Please keep the app open');
    final bool isDone = await data.uploadMedia(filePaths);
    isUploading.value = false;

    if (isDone) {
      Get.snackbar('Uploaded', doneText);
    }
  }

  Future<void> addPhotos() async {
    ImagePicker picker = ImagePicker();
    List<XFile> files = await picker.pickMultiImage();
    if (files.isEmpty) {
      return; // nothing picked
    }

    List<String> paths = [];
    for (var file in files) {
      paths.add(file.path);
    }
    await upload(paths, '${files.length} photo(s) added');
  }

  Future<void> addVideo() async {
    ImagePicker picker = ImagePicker();
    XFile? file = await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) {
      return; // nothing picked
    }
    await upload([file.path], 'Your video was added');
  }

  Future<void> setCover(MediaModel item) async {
    final bool isDone = await data.setCover(item);
    if (isDone) {
      Get.snackbar('Cover changed', 'This photo now shows first in search');
    }
  }

  Future<void> delete(MediaModel item) async {
    final bool isDone = await data.deleteMedia(item);
    if (isDone) {
      Get.snackbar('Deleted', '${item.title} was removed');
    }
  }

  // "Finish setup": the server made the venue live after the first photo
  void finishSetup() {
    if (venue().photos().isEmpty) {
      Get.snackbar('Add a photo', 'Customers need at least one photo of your venue');
      return;
    }
    Get.find<ManagerNavController>().changeIndex(0);
    Get.offAll(() => const ManagerNavBar());
    Get.snackbar('Your venue is live', 'Customers can now find and book it');
  }
}
