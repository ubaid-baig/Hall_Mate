class ApiConstants {
  static const String baseUrl = 'https://hardness-doozy-helping.ngrok-free.dev';

  static const String signUpApi = '$baseUrl/api/auth/signup';
  static const String logInApi = '$baseUrl/api/auth/login';
  static const String meApi = '$baseUrl/api/auth/me';
  static const String mePhotoApi = '$baseUrl/api/auth/me/photo';
  static const String changePasswordApi = '$baseUrl/api/auth/change-password';
  static const String forgotPasswordApi = '$baseUrl/api/auth/forgot-password';
  static const String resetPasswordApi = '$baseUrl/api/auth/reset-password';

  static const String optionsApi = '$baseUrl/api/options';
  static const String venuesApi = '$baseUrl/api/venues';
  static const String favouritesApi = '$baseUrl/api/favourites';
  static const String bookingsApi = '$baseUrl/api/bookings';
  static const String chatsApi = '$baseUrl/api/chats';
  static const String notificationsApi = '$baseUrl/api/notifications';

  static const String dashboardApi = '$baseUrl/api/manager/dashboard';
  static const String managerVenueApi = '$baseUrl/api/manager/venue';
  static const String managerMediaApi = '$baseUrl/api/manager/venue/media';

  // A photo or video from the server, like /uploads/venues/a.jpg
  static String fileUrl(String path) {
    return '$baseUrl$path';
  }
}
