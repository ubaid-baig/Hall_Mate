// Naya booking request jo customer server ko bhejta hai.
// Yeh model sirf BHEJNE ke liye hai, is liye is mein toJson() hai.
//
// toJson()  = Dart object  ->  Map  (phir ApiController jsonEncode karke text bana deta hai)
// fromJson() = Map  ->  Dart object (yeh baaki models mein hai, server ka jawab parhne ke liye)
class BookingRequestModel {
  String venueId;
  String eventType;
  String eventDate; // '2026-12-19' (server yehi format maangta hai)
  int guests;
  int amount;

  BookingRequestModel({
    required this.venueId,
    required this.eventType,
    required this.eventDate,
    required this.guests,
    required this.amount,
  });

  // Map ki keys wohi hain jo server req.body mein parhta hai
  Map<String, dynamic> toJson() {
    return {
      'venueId': venueId,
      'eventType': eventType,
      'eventDate': eventDate,
      'guests': guests,
      'amount': amount,
    };
  }
}
