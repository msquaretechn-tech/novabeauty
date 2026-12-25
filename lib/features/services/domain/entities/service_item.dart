import 'additional_charge.dart';

class ServiceItem {
  final String id;
  final String categoryId;
  final String filter;
  final String name;
  final String? image;
  final String? heroImage;
  final double rating;
  final int reviewCount;
  final int durationMinutes;
  final String kit;
  final String description;
  final String details;
  final List<String> included;
  final List<String> ingredients;
  final double price;
  final String beauticianName;
  final String beauticianRole;
  final List<AdditionalCharge> additionalCharges;
  final double additionalChargesTotal;
  final String? extraChargesLabel;

  const ServiceItem({
    required this.id,
    required this.categoryId,
    required this.filter,
    required this.name,
    required this.image,
    required this.heroImage,
    required this.rating,
    required this.reviewCount,
    required this.durationMinutes,
    required this.kit,
    required this.description,
    required this.details,
    required this.included,
    required this.ingredients,
    required this.price,
    required this.beauticianName,
    required this.beauticianRole,
    this.additionalCharges = const [],
    this.additionalChargesTotal = 0,
    this.extraChargesLabel,
  });
}
