import '../../../../shared/models/app_user.dart';

class UserProfile {
  final AppUser user;
  final String cardLabel;
  final double walletBalance;
  final String language;
  final bool notificationsOn;

  const UserProfile({
    required this.user,
    required this.cardLabel,
    required this.walletBalance,
    required this.language,
    required this.notificationsOn,
  });

  UserProfile copyWith({bool? notificationsOn}) => UserProfile(
    user: user,
    cardLabel: cardLabel,
    walletBalance: walletBalance,
    language: language,
    notificationsOn: notificationsOn ?? this.notificationsOn,
  );
}
