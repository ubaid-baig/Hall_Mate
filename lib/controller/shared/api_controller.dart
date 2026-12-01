import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiController {
  static const Duration timeLimit = Duration(seconds: 20);
  static const Duration uploadTimeLimit = Duration(minutes: 2);

  Future<void> saveToken({required String token}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<String> getToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> removeToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  Future<Map<String, String>> makeHeaders(bool isToken) async {
    Map<String, String> myHeader = {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (isToken) {
      String token = await getToken();
      myHeader.addAll({'Authorization': 'Bearer $token'});
    }
    return myHeader;
  }

  (int, String) noAnswer(Object e) {
    print('EXCEPTION==> $e');
    return (
      600,
      jsonEncode({'message': 'Cannot reach the server. Check that the server and ngrok are running.'}),
    );
  }

  // Turns the server's answer into a Map. Never crashes, even on a wrong answer.
  static Map<String, dynamic> readJson(String body) {
    try {
      return jsonDecode(body);
    } catch (e) {
      return {'message': 'The server sent an answer the app could not read'};
    }
  }

  Future<(int, String)> get({
    required String url,
    bool isToken = false,
    Map<String, String>? queryParams,
  }) async {
    Uri uri = Uri.parse(url);
    if (queryParams != null) {
      uri = uri.replace(queryParameters: queryParams);
    }
    try {
      var response = await http.get(uri, headers: await makeHeaders(isToken)).timeout(timeLimit);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }

  Future<(int, String)> post({
    required String url,
    Map<String, dynamic>? body,
    bool isToken = false,
  }) async {
    try {
      var response = await http
          .post(Uri.parse(url), body: jsonEncode(body ?? {}), headers: await makeHeaders(isToken))
          .timeout(timeLimit);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }

  Future<(int, String)> put({
    required String url,
    Map<String, dynamic>? body,
    bool isToken = false,
  }) async {
    try {
      var response = await http
          .put(Uri.parse(url), body: jsonEncode(body ?? {}), headers: await makeHeaders(isToken))
          .timeout(timeLimit);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }

  Future<(int, String)> patch({
    required String url,
    Map<String, dynamic>? body,
    bool isToken = false,
  }) async {
    try {
      var response = await http
          .patch(Uri.parse(url), body: jsonEncode(body ?? {}), headers: await makeHeaders(isToken))
          .timeout(timeLimit);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }

  Future<(int, String)> delete({required String url, bool isToken = false}) async {
    try {
      var response = await http.delete(Uri.parse(url), headers: await makeHeaders(isToken)).timeout(timeLimit);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }

  // Photo or video? Read from the end of the file name.
  MediaType fileType(String filePath) {
    String extension = filePath.split('.').last.toLowerCase();
    if (extension == 'png') return MediaType('image', 'png');
    if (extension == 'webp') return MediaType('image', 'webp');
    if (extension == 'heic') return MediaType('image', 'heic');
    if (extension == 'mp4') return MediaType('video', 'mp4');
    if (extension == 'mov') return MediaType('video', 'quicktime');
    if (extension == '3gp') return MediaType('video', '3gpp');
    if (extension == 'mkv') return MediaType('video', 'x-matroska');
    return MediaType('image', 'jpeg');
  }

  // Sends files picked with image_picker.
  // fieldName: 'files' for venue photos/videos, 'photo' for the profile photo.
  Future<(int, String)> upload({
    required String url,
    required String fieldName,
    required List<String> filePaths,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(url));
      String token = await getToken();
      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'ngrok-skip-browser-warning': 'true',
      });

      for (String filePath in filePaths) {
        request.files.add(
          await http.MultipartFile.fromPath(fieldName, filePath, contentType: fileType(filePath)),
        );
      }

      var streamedResponse = await request.send().timeout(uploadTimeLimit);
      var response = await http.Response.fromStream(streamedResponse);
      return (response.statusCode, response.body);
    } catch (e) {
      return noAnswer(e);
    }
  }
}
