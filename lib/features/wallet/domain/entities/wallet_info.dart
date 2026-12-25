class WalletTransaction {
  final String id;
  final String type;
  final double amount;
  final String description;
  final String? referenceId;
  final DateTime? createdAt;

  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    this.referenceId,
    this.createdAt,
  });

  bool get isCredit => type.toLowerCase() == 'credit';

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? json['transaction_type'] ?? 'credit')
        .toString()
        .trim()
        .toLowerCase();
    final rawDesc =
        (json['description'] ??
                json['title'] ??
                json['remark'] ??
                json['reason'] ??
                (rawType == 'debit' ? 'Wallet Debit' : 'Wallet Credit'))
            .toString()
            .trim();
    final rawRef =
        (json['reference_id'] ?? json['booking_id'] ?? json['order_id'])
            ?.toString()
            .trim();

    return WalletTransaction(
      id: (json['id'] ?? '').toString(),
      type: rawType,
      amount: double.tryParse('${json['amount'] ?? 0}') ?? 0,
      description: rawDesc.isNotEmpty ? rawDesc : 'Wallet Transaction',
      referenceId: (rawRef != null && rawRef.isNotEmpty) ? rawRef : null,
      createdAt: (json['created_at'] ?? json['date']) != null
          ? DateTime.tryParse((json['created_at'] ?? json['date']).toString())
          : null,
    );
  }
}

class WalletInfo {
  final double walletBalance;
  final double totalCredited;
  final double totalDebited;
  final List<WalletTransaction> transactions;
  final int currentPage;
  final int totalPages;

  const WalletInfo({
    required this.walletBalance,
    required this.totalCredited,
    required this.totalDebited,
    required this.transactions,
    this.currentPage = 1,
    this.totalPages = 1,
  });

  bool get hasMore => currentPage < totalPages;

  WalletInfo copyWith({
    double? walletBalance,
    double? totalCredited,
    double? totalDebited,
    List<WalletTransaction>? transactions,
    int? currentPage,
    int? totalPages,
  }) {
    return WalletInfo(
      walletBalance: walletBalance ?? this.walletBalance,
      totalCredited: totalCredited ?? this.totalCredited,
      totalDebited: totalDebited ?? this.totalDebited,
      transactions: transactions ?? this.transactions,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
    );
  }

  factory WalletInfo.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pagination = json['pagination'] is Map<String, dynamic>
        ? json['pagination'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawList = json['transactions'] ?? json['items'] ?? json['history'];
    final items = rawList is List
        ? rawList
              .whereType<Map<String, dynamic>>()
              .map(WalletTransaction.fromJson)
              .toList()
        : const <WalletTransaction>[];

    final balance =
        double.tryParse(
          '${json['wallet_balance'] ?? json['balance'] ?? summary['wallet_balance'] ?? 0}',
        ) ??
        0;
    final credited =
        double.tryParse(
          '${json['total_credited'] ?? summary['total_credited'] ?? 0}',
        ) ??
        0;
    final debited =
        double.tryParse(
          '${json['total_debited'] ?? summary['total_debited'] ?? 0}',
        ) ??
        0;

    final page =
        int.tryParse('${pagination['page'] ?? json['page'] ?? 1}') ?? 1;
    final pages =
        int.tryParse(
          '${pagination['total_pages'] ?? pagination['pages'] ?? json['total_pages'] ?? 1}',
        ) ??
        1;

    return WalletInfo(
      walletBalance: balance,
      totalCredited: credited,
      totalDebited: debited,
      transactions: items,
      currentPage: page,
      totalPages: pages < 1 ? 1 : pages,
    );
  }
}
