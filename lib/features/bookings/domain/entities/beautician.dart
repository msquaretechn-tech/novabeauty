class Beautician {
  final int id;
  final String name;
  final String city;
  final String? profilePic;
  final double rating;
  final int totalReviews;
  final int completedJobs;
  final int experience;
  final List<String> skills;
  final String status;
  final bool isOnline;

  const Beautician({
    required this.id,
    required this.name,
    required this.city,
    this.profilePic,
    this.rating = 0,
    this.totalReviews = 0,
    this.completedJobs = 0,
    this.experience = 0,
    this.skills = const [],
    this.status = '',
    this.isOnline = false,
  });

  factory Beautician.fromJson(Map<String, dynamic> json) {
    final pic = (json['profile_pic'] ?? json['photo'] ?? json['image'])
        ?.toString()
        .trim();
    return Beautician(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString().trim(),
      city: (json['city'] ?? '').toString().trim(),
      profilePic: (pic != null && pic.isNotEmpty) ? pic : null,
      rating: _toDouble(json['rating']),
      totalReviews: _toInt(json['total_reviews']),
      completedJobs: _toInt(json['completed_jobs']),
      experience: _toInt(json['experience']),
      skills: parseSkills(
        json['skills'] ?? json['specialties'] ?? json['expertise'],
      ),
      status: (json['status'] ?? '').toString().trim(),
      isOnline: json['is_online'] == true ||
          json['status']?.toString().toLowerCase() == 'online',
    );
  }

  /// Parses skills from either a JSON list or a comma-separated string.
  static List<String> parseSkills(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    final text = raw.toString().trim();
    if (text.isEmpty) return const [];
    return text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Concise single-line summary for cards and booking drafts.
  String get summaryRole {
    final parts = <String>[];
    if (experience > 0) parts.add('$experience yrs exp');
    if (completedJobs > 0) parts.add('$completedJobs jobs');
    if (totalReviews > 0) parts.add('$totalReviews reviews');
    return parts.isEmpty ? 'Beauty Expert' : parts.join(' · ');
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }
}
