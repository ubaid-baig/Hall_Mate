// One chat message.
class MessageModel {
  String text;
  bool byManager; // true = the venue sent it, false = the customer sent it
  DateTime sentAt;

  MessageModel({
    required this.text,
    required this.byManager,
    required this.sentAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      text: json['text'] ?? '',
      byManager: json['byManager'] ?? false,
      sentAt: DateTime.parse(json['sentAt']).toLocal(),
    );
  }
}

// One conversation between a customer and a venue.
// The customer sees it in Chat, the manager sees the same one in her Chat.
class ChatModel {
  String id;
  String venueId;
  String venueName;
  String venuePhoto; // colour of the circle
  String managerName;
  String customerName;
  String? bookingId; // the booking this chat is about (can be null)
  String bookingCode; // 'HM-1042'
  DateTime? bookingDate;
  String bookingStatus;
  List<MessageModel> messages;
  int unreadForCustomer;
  int unreadForManager;

  ChatModel({
    required this.id,
    required this.venueId,
    required this.venueName,
    required this.venuePhoto,
    required this.managerName,
    required this.customerName,
    required this.messages,
    this.bookingId,
    this.bookingCode = '',
    this.bookingDate,
    this.bookingStatus = '',
    this.unreadForCustomer = 0,
    this.unreadForManager = 0,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    List<MessageModel> messageList = [];
    for (var item in json['messages'] ?? []) {
      messageList.add(MessageModel.fromJson(item));
    }

    return ChatModel(
      id: json['id'] ?? '',
      venueId: json['venueId'] ?? '',
      venueName: json['venueName'] ?? '',
      venuePhoto: 'emerald',
      managerName: json['managerName'] ?? '',
      customerName: json['customerName'] ?? '',
      bookingId: json['bookingId'],
      bookingCode: json['bookingCode'] ?? '',
      bookingDate: json['bookingDate'] == null ? null : DateTime.parse(json['bookingDate']),
      bookingStatus: json['bookingStatus'] ?? '',
      messages: messageList,
      unreadForCustomer: json['unreadForCustomer'] ?? 0,
      unreadForManager: json['unreadForManager'] ?? 0,
    );
  }

  // Shown while a chat is not loaded yet (so the screen never crashes)
  factory ChatModel.empty(String id) {
    return ChatModel(
      id: id,
      venueId: '',
      venueName: '',
      venuePhoto: 'emerald',
      managerName: '',
      customerName: '',
      messages: [],
    );
  }

  // The last message text, shown in the chat list
  String lastText() {
    if (messages.isEmpty) {
      return 'No messages yet';
    }
    return messages.last.text;
  }

  // The time of the last message, for example '4:32 pm'
  DateTime? lastTime() {
    if (messages.isEmpty) {
      return null;
    }
    return messages.last.sentAt;
  }
}
