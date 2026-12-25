class ReferralHistoryItem {
  final String name;
  final String status;
  final num reward;
  final DateTime? createdAt;

  const ReferralHistoryItem({
    required this.name,
    required this.status,
    required this.reward,
    this.createdAt,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';

  factory ReferralHistoryItem.fromJson(Map<String, dynamic> json) {
    return ReferralHistoryItem(
      name: (json['name'] ?? json['referred_name'] ?? 'Friend').toString(),
      status: (json['status'] ?? 'pending').toString(),
      reward: num.tryParse('${json['reward'] ?? json['reward_amount'] ?? 0}') ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class ReferralInfo {
  final String referralCode;
  final String shareLink;
  final String shareMessage;
  final num rewardAmount;
  final num signupBonus;
  final num totalEarned;
  final List<ReferralHistoryItem> referrals;

  const ReferralInfo({
    required this.referralCode,
    required this.shareLink,
    required this.shareMessage,
    required this.rewardAmount,
    required this.signupBonus,
    required this.totalEarned,
    required this.referrals,
  });

  factory ReferralInfo.fromJson(Map<String, dynamic> json) {
    final code = (json['referral_code'] ?? '').toString().trim();
    final link = (json['share_link'] ?? '').toString().trim();
    final resolvedLink =
        link.isNotEmpty ? link : 'https://novabeauty.org.in/ref/$code';
    final reward =
        num.tryParse('${json['reward_amount'] ?? json['referrer_bonus'] ?? 50}') ??
        50;
    final signup =
        num.tryParse('${json['signup_bonus'] ?? reward}') ?? reward;
    final rawMessage = (json['share_message'] ?? '').toString().trim();
    final resolvedMessage = rawMessage.isNotEmpty
        ? rawMessage
        : 'Join Nova Beauty & get ₹$signup sign-up bonus! '
            'Use my referral code $code or tap: $resolvedLink';

    final rawList = json['referrals'];
    final items = rawList is List
        ? rawList
              .whereType<Map<String, dynamic>>()
              .map(ReferralHistoryItem.fromJson)
              .toList()
        : const <ReferralHistoryItem>[];

    return ReferralInfo(
      referralCode: code,
      shareLink: resolvedLink,
      shareMessage: resolvedMessage,
      rewardAmount: reward,
      signupBonus: signup,
      totalEarned: num.tryParse('${json['total_earned'] ?? 0}') ?? 0,
      referrals: items,
    );
  }
}
