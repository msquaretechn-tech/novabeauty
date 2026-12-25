class AppUser {
  final int? id;
  final String name;
  final String phone;
  final String email;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? city;
  final String? address;
  final String? profilePic;
  final String? role;
  final String? status;
  final String? walletBalance;
  final String? referralCode;
  final DateTime? createdAt;

  const AppUser({
    this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.gender,
    this.dateOfBirth,
    this.city,
    this.address,
    this.profilePic,
    this.role,
    this.status,
    this.walletBalance,
    this.referralCode,
    this.createdAt,
  });

  String get firstName => name.split(' ').first;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id']}'),
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      gender: json['gender'] as String?,
      dateOfBirth: (json['dob'] ?? json['date_of_birth']) != null
          ? DateTime.tryParse((json['dob'] ?? json['date_of_birth']).toString())
          : null,
      city: json['city'] as String?,
      address: (json['address'] ?? json['full_address'])?.toString(),
      profilePic: (json['profile_pic'] ?? json['profilePic'])?.toString(),
      role: json['role'] as String?,
      status: json['status'] as String?,
      walletBalance: json['wallet_balance']?.toString(),
      referralCode: json['referral_code']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'name': name,
    'phone': phone,
    'email': email,
    if (gender != null) 'gender': gender,
    if (dateOfBirth != null) 'dob': dateOfBirth!.toIso8601String(),
    if (city != null) 'city': city,
    if (address != null) 'address': address,
    if (profilePic != null) 'profile_pic': profilePic,
    if (role != null) 'role': role,
    if (status != null) 'status': status,
    if (walletBalance != null) 'wallet_balance': walletBalance,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };

  AppUser copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? city,
    String? address,
    String? profilePic,
    String? role,
    String? status,
    String? walletBalance,
    DateTime? createdAt,
  }) => AppUser(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    gender: gender ?? this.gender,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    city: city ?? this.city,
    address: address ?? this.address,
    profilePic: profilePic ?? this.profilePic,
    role: role ?? this.role,
    status: status ?? this.status,
    walletBalance: walletBalance ?? this.walletBalance,
    referralCode: referralCode,
    createdAt: createdAt ?? this.createdAt,
  );
}
