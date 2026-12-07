// One photo or video of a venue.
class MediaModel {
  String id; // the server's id (used to set the cover or delete it)
  String title; // for example 'Main hall'
  bool isVideo;

  // The colour of the grey box when there is no picture
  // ('emerald', 'marigold' or 'slate')
  String photoStyle;

  // The address of the file on the server, like /uploads/venues/a.jpg
  String? url;

  // A photo picked from the phone that is not uploaded yet
  String? filePath;

  MediaModel({
    this.id = '',
    required this.title,
    this.isVideo = false,
    this.photoStyle = 'emerald',
    this.url,
    this.filePath,
  });

  factory MediaModel.fromJson(Map<String, dynamic> json) {
    return MediaModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      isVideo: json['isVideo'] ?? false,
      url: json['url'],
    );
  }
}

// One review a customer wrote after the event.
class ReviewModel {
  String customerName;
  String eventLine; // for example 'Walima · Nov 2026'
  int rating; // 1 to 5
  String text;

  ReviewModel({
    required this.customerName,
    required this.eventLine,
    required this.rating,
    required this.text,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      customerName: json['customerName'] ?? '',
      eventLine: json['eventLine'] ?? '',
      rating: json['rating'] ?? 0,
      text: json['text'] ?? '',
    );
  }
}

class VenueModel {
  String id;
  String name;
  String type; // 'Ballroom', 'Banquet' or 'Outdoor'
  String area; // for example 'Gulshan-e-Iqbal'
  String address;
  double? latitude;
  double? longitude;
  String locationAddress;
  int rent; // rent for one event, in rupees
  int minGuests;
  int maxGuests;
  String about;
  List<String> features; // for example ['Family hall', 'Parking']
  String photoStyle; // colour of the box when there is no photo
  String managerName;

  // false = the manager has not finished the setup, so customers can't see it
  bool isLive;

  List<MediaModel> media;
  List<ReviewModel> reviews;

  // The coming dates that are already taken
  List<DateTime> bookedDates;

  // true = the logged-in customer saved it (the heart)
  bool isFavourite;

  VenueModel({
    required this.id,
    required this.name,
    required this.type,
    required this.area,
    required this.address,
    this.latitude,
    this.longitude,
    this.locationAddress = '',
    required this.rent,
    required this.minGuests,
    required this.maxGuests,
    required this.about,
    required this.features,
    required this.photoStyle,
    required this.managerName,
    required this.isLive,
    required this.media,
    required this.reviews,
    this.bookedDates = const <DateTime>[],
    this.isFavourite = false,
  });

  factory VenueModel.fromJson(Map<String, dynamic> json) {
    List<MediaModel> mediaList = [];
    for (var item in json['media'] ?? []) {
      mediaList.add(MediaModel.fromJson(item));
    }

    List<ReviewModel> reviewList = [];
    for (var item in json['reviews'] ?? []) {
      reviewList.add(ReviewModel.fromJson(item));
    }

    List<DateTime> dates = [];
    for (var item in json['bookedDates'] ?? []) {
      dates.add(DateTime.parse(item));
    }

    return VenueModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'Banquet',
      area: json['area'] ?? '',
      address: json['address'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationAddress: json['locationAddress'] ?? '',
      rent: json['rent'] ?? 0,
      minGuests: json['minGuests'] ?? 0,
      maxGuests: json['maxGuests'] ?? 0,
      about: json['about'] ?? '',
      features: List<String>.from(json['features'] ?? []),
      photoStyle: 'emerald',
      managerName: json['managerName'] ?? '',
      isLive: json['isLive'] ?? false,
      media: mediaList,
      reviews: reviewList,
      bookedDates: dates,
      isFavourite: json['isFavourite'] ?? false,
    );
  }

  // Shown while a venue is not loaded yet (so the screen never crashes)
  factory VenueModel.empty(String id) {
    return VenueModel(
      id: id,
      name: '',
      type: 'Banquet',
      area: '',
      address: '',
      rent: 0,
      minGuests: 0,
      maxGuests: 0,
      about: '',
      features: [],
      photoStyle: 'emerald',
      managerName: '',
      isLive: false,
      media: [],
      reviews: [],
    );
  }

  // "Gulshan-e-Iqbal · up to 500 guests"
  String subtitle() {
    return '$area · up to $maxGuests guests';
  }

  // The photos only (videos are left out)
  List<MediaModel> photos() {
    List<MediaModel> result = [];
    for (var item in media) {
      if (!item.isVideo) {
        result.add(item);
      }
    }
    return result;
  }

  List<MediaModel> videos() {
    List<MediaModel> result = [];
    for (var item in media) {
      if (item.isVideo) {
        result.add(item);
      }
    }
    return result;
  }

  // The cover is always the first photo in the list.
  // null when the venue has no photo yet.
  MediaModel? cover() {
    final List<MediaModel> list = photos();
    if (list.isEmpty) {
      return null;
    }
    return list.first;
  }

  // The cover, or a grey box when there is no photo yet
  MediaModel coverOrPlaceholder() {
    final MediaModel? photo = cover();
    if (photo == null) {
      return MediaModel(title: 'No photo yet', photoStyle: photoStyle);
    }
    return photo;
  }

  // "15 photos · 1 video". With no video, only "3 photos".
  String mediaCountText() {
    final int p = photos().length;
    final int v = videos().length;
    final String photoText = '$p photo${p == 1 ? '' : 's'}';
    if (v == 0) {
      return photoText;
    }
    return '$photoText · $v video${v == 1 ? '' : 's'}';
  }

  // Average of all the review stars, for example 4.3
  double averageRating() {
    if (reviews.isEmpty) {
      return 0;
    }
    int total = 0;
    for (var review in reviews) {
      total = total + review.rating;
    }
    return total / reviews.length;
  }

  // "4.3", or "New" when there are no reviews yet
  String ratingText() {
    if (reviews.isEmpty) {
      return 'New';
    }
    return averageRating().toStringAsFixed(1);
  }

  bool hasLocation() {
    return latitude != null && longitude != null;
  }
}