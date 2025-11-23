class TutorBooking {
  final int bookingId;
  final String offerTitle;
  final String studentName;
  String status; // not final so we can update locally
  final DateTime createdAt;

  TutorBooking({
    required this.bookingId,
    required this.offerTitle,
    required this.studentName,
    required this.status,
    required this.createdAt,
  });
}
