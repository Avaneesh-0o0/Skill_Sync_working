class SkillOffer {
  final int? offerId;
  final String title;
  final String tutorName;
  final String skillName;
  final String mode;
  final double pricePerSession;
  final int durationMinutes;

  SkillOffer({
    this.offerId,
    required this.title,
    required this.tutorName,
    required this.skillName,
    required this.mode,
    required this.pricePerSession,
    required this.durationMinutes,
  });
}
