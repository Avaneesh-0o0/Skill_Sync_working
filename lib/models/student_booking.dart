class StudentBooking {
  final int bookingId;
  final String offerTitle;
  final String tutorName;
  final String status;
  final DateTime createdAt;
  final String? sessionLink;

  StudentBooking({
    required this.bookingId,
    required this.offerTitle,
    required this.tutorName,
    required this.status,
    required this.createdAt,
    this.sessionLink,
  });

  factory StudentBooking.fromJson(Map<String, dynamic> json) {
    return StudentBooking(
      bookingId: json['booking_id'] as int,
      offerTitle: json['offer_title'] ?? '',
      tutorName: json['tutor_name'] ?? '',
      status: json['status'] ?? 'PENDING',
      createdAt: DateTime.parse(json['created_at']),
      sessionLink: json['session_link'],
    );
  }
}
