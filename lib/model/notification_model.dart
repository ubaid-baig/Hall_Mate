import 'package:hall_mate/utils/app_format.dart';

class NotificationModel {
  String id;
  bool forManager; // true = for a venue manager, false = for a customer
  String? venueId; // manager notifications: which venue's manager sees it
  String? customerName; // customer notifications: which customer sees it

  // Decides the icon: request, counter, accepted, declined, payment,
  // review or message
  String iconType;
  String title;
  String message;
  String group; // 'TODAY', 'YESTERDAY' or 'EARLIER'
  String time; // for example 'Just now', '11:02 am', '23 Nov'
  bool isUnread;
  String? bookingId; // opens this booking when tapped
  String? chatId; // opens this chat when tapped

  NotificationModel({
    this.id = '',
    required this.forManager,
    required this.iconType,
    required this.title,
    required this.message,
    required this.group,
    required this.time,
    this.venueId,
    this.customerName,
    this.isUnread = true,
    this.bookingId,
    this.chatId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final DateTime created = DateTime.parse(json['createdAt']).toLocal();
    final DateTime createdDay = DateTime(created.year, created.month, created.day);
    final int daysAgo = AppFormat.today().difference(createdDay).inDays;

    // TODAY / YESTERDAY / EARLIER, and the time shown on the right
    String group = 'EARLIER';
    String time = '${created.day} ${AppFormat.monthNames[created.month - 1]}';
    if (daysAgo <= 0) {
      group = 'TODAY';
      time = AppFormat.time(created);
      if (DateTime.now().difference(created).inMinutes < 1) {
        time = 'Just now';
      }
    } else if (daysAgo == 1) {
      group = 'YESTERDAY';
      time = AppFormat.time(created);
    }

    return NotificationModel(
      id: json['id'] ?? '',
      forManager: false,
      iconType: json['iconType'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      group: group,
      time: time,
      isUnread: json['isUnread'] ?? false,
      bookingId: json['bookingId'],
      chatId: json['chatId'],
    );
  }
}
