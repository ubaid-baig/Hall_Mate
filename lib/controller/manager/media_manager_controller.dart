import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/venue_model.dart';
import 'package:hall_mate/view/manager/manager_nav_bar.dart';
import 'package:image_picker/image_picker.dart';

// Photos & videos of the manager's venue.
// Har badlaav server par jaata hai, phir customers ko Search,
// Venue detail aur Media gallery mein nayi photos dikhti hain.
class MediaManagerController extends GetxController {
  final ApiController api = ApiController();

  Rx<VenueModel> venue = VenueModel.empty('').obs;
  RxBool isLoading = true.obs;
  RxBool isUploading = false.obs;

  @override
  void onInit() {
    loadVenue();
    super.onInit();
  }

  // GET /api/manager/venue -> saari photos aur videos
  Future<void> loadVenue() async {
    var response = await api.get(url: ApiConstants.managerVenueApi, isToken: true);
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      venue.value = VenueModel.fromJson(json['venue']);
    }
    isLoading.value = false;
  }

  // Upload, cover, delete -> teeno ka jawab nayi venue hai
  bool readVenueAnswer((int, String) response) {
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200 || response.$1 == 201) {
      venue.value = VenueModel.fromJson(json['venue']);
      return true;
    }
    Get.snackbar('Not saved', '${json['message']}');
    return false;
  }

  // The grid has 3 tiles in a row. This cuts the list into rows of 3.
  List<List<MediaModel>> rows() {
    final List<MediaModel> all = venue.value.media;
    List<List<MediaModel>> result = [];
    for (int i = 0; i < all.length; i = i + 3) {
      final int end = i + 3 < all.length ? i + 3 : all.length;
      result.add(all.sublist(i, end));
    }
    return result;
  }

  // The cover is the first photo
  bool isCover(MediaModel item) {
    return venue.value.cover() == item;
  }

  // POST /api/manager/venue/media (form-data, field "files")
  Future<void> upload(List<String> filePaths, String doneText) async {
    if (isUploading.value) {
      Get.snackbar('Please wait', 'The last upload is still going');
      return;
    }

    isUploading.value = true;
    Get.snackbar('Uploading', 'Please keep the app open');
    var response = await api.upload(
      url: ApiConstants.managerMediaApi,
      fieldName: 'files',
      filePaths: filePaths,
    );
    isUploading.value = false;

    if (readVenueAnswer(response)) {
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

  // PATCH /api/manager/venue/media/:id/cover
  Future<void> setCover(MediaModel item) async {
    var response = await api.patch(
      url: '${ApiConstants.managerMediaApi}/${item.id}/cover',
      isToken: true,
    );
    if (readVenueAnswer(response)) {
      Get.snackbar('Cover changed', 'This photo now shows first in search');
    }
  }

  // DELETE /api/manager/venue/media/:id
  Future<void> delete(MediaModel item) async {
    var response = await api.delete(
      url: '${ApiConstants.managerMediaApi}/${item.id}',
      isToken: true,
    );
    if (readVenueAnswer(response)) {
      Get.snackbar('Deleted', '${item.title} was removed');
    }
  }

  // "Finish setup": pehli photo ke baad server ne venue live kar di.
  // ManagerNavBar makes its own ManagerNavController, so it opens on the Dashboard tab.
  void finishSetup() {
    if (venue.value.photos().isEmpty) {
      Get.snackbar('Add a photo', 'Customers need at least one photo of your venue');
      return;
    }
    Get.offAll(() => ManagerNavBar());
    Get.snackbar('Your venue is live', 'Customers can now find and book it');
  }
}