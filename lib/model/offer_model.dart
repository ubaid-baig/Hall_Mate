import 'package:hall_mate/model/venue_model.dart';

// One price sent during the bargaining.
class OfferModel {
  int amount; // total rent offered, in rupees
  bool byManager; // true = the venue sent it, false = the customer sent it
  DateTime sentAt;

  OfferModel({
    required this.amount,
    required this.byManager,
    required this.sentAt,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    return OfferModel(
      amount: json['amount'] ?? 0,
      byManager: json['byManager'] ?? false,
      sentAt: DateTime.parse(json['sentAt']).toLocal(),
    );
  }
}

// One booking between a customer and a venue.
//
// Status flow:
// Requested -> Negotiating -> Accepted -> Confirmed -> Completed
// (or Declined by the manager)
class BookingModel {
  String id; // server ki id (API calls mein yehi jaati hai)
  String code; // jo number user dekhta hai, jaise 'HM-1042'
  String venueId;
  String venueName;
  String venuePhoto; // colour of the venue box when there is no photo
  String? venueCoverUrl; // venue ki cover photo (server se)
  String managerName; // sirf detail screen par aata hai
  String customerName;
  String customerPhone;
  String eventType; // Walima, Barat, Mehndi, Birthday, Corporate
  DateTime eventDate;
  int guests;
  int listedRent; // the venue's rent when the request was sent
  String status;
  List<OfferModel> offers;
  String paymentMethod; // filled when the advance is paid
  bool isReviewed;

  BookingModel({
    required this.id,
    this.code = '',
    required this.venueId,
    required this.venueName,
    required this.venuePhoto,
    this.venueCoverUrl,
    this.managerName = '',
    required this.customerName,
    required this.customerPhone,
    required this.eventType,
    required this.eventDate,
    required this.guests,
    required this.listedRent,
    required this.status,
    required this.offers,
    this.paymentMethod = '',
    this.isReviewed = false,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    List<OfferModel> offerList = [];
    for (var item in json['offers'] ?? []) {
      offerList.add(OfferModel.fromJson(item));
    }

    return BookingModel(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      venueId: json['venueId'] ?? '',
      venueName: json['venueName'] ?? '',
      venuePhoto: 'emerald',
      venueCoverUrl: json['venueCoverUrl'],
      managerName: json['managerName'] ?? '',
      customerName: json['customerName'] ?? '',
      customerPhone: json['customerPhone'] ?? '',
      eventType: json['eventType'] ?? '',
      eventDate: DateTime.parse(json['eventDate']),
      guests: json['guests'] ?? 0,
      listedRent: json['listedRent'] ?? 0,
      status: json['status'] ?? '',
      offers: offerList,
      paymentMethod: json['paymentMethod'] ?? '',
      isReviewed: json['isReviewed'] ?? false,
    );
  }

  // Shown while a booking is not loaded yet (so the screen never crashes)
  factory BookingModel.empty(String id) {
    return BookingModel(
      id: id,
      venueId: '',
      venueName: '',
      venuePhoto: 'emerald',
      customerName: '',
      customerPhone: '',
      eventType: '',
      eventDate: DateTime.now(),
      guests: 0,
      listedRent: 0,
      status: 'Loading',
      offers: [OfferModel(amount: 0, byManager: false, sentAt: DateTime.now())],
    );
  }

  // Booking card ki photo: venue ki cover, warna rang wala box
  MediaModel venueCover() {
    return MediaModel(title: venueName, photoStyle: venuePhoto, url: venueCoverUrl);
  }

  // ══════════════ All the booking maths lives here ══════════════

  // The advance is 25% of the price. ( ~/ divides and drops the decimals )
  static int advanceOf(int amount) {
    return amount ~/ 4;
  }

  // "17% below the listed rent"
  // percent = (listed - amount) x 100 / listed, rounded
  static String compareWithListed(int amount, int listed) {
    if (amount <= 0) {
      return 'Enter your price';
    }
    if (amount == listed) {
      return 'Same as the listed rent';
    }
    if (amount < listed) {
      final int percent = ((listed - amount) * 100 / listed).round();
      return '$percent% below the listed rent';
    }
    final int percent = ((amount - listed) * 100 / listed).round();
    return '$percent% above the listed rent';
  }

  OfferModel latestOffer() {
    return offers.last;
  }

  // The price both sides agreed on (the latest offer once it is accepted)
  int agreedAmount() {
    return latestOffer().amount;
  }

  int advance() {
    return advanceOf(agreedAmount());
  }

  // What is left to pay at the venue
  int balance() {
    return agreedAmount() - advance();
  }

  // The date the customer sent the request = time of the first offer
  DateTime requestedOn() {
    return offers.first.sentAt;
  }

  // Still bargaining?
  bool isOpen() {
    return status == 'Requested' || status == 'Negotiating';
  }

  // The customer sent the latest offer, so the manager must answer
  bool isManagerTurn() {
    return isOpen() && !latestOffer().byManager;
  }

  // The manager sent the latest offer, so the customer must answer
  bool isCustomerTurn() {
    return isOpen() && latestOffer().byManager;
  }

  // Which circle of the step tracker is lit.
  // 5 = every step done (Completed)
  int stepIndex() {
    if (status == 'Negotiating') {
      return 1;
    } else if (status == 'Accepted') {
      return 2;
    } else if (status == 'Confirmed') {
      return 3;
    } else if (status == 'Completed') {
      return 5;
    }
    return 0; // Requested
  }
}
