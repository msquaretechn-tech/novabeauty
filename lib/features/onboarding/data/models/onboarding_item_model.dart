import '../../domain/entities/onboarding_item.dart';

class OnboardingItemModel extends OnboardingItem {
  const OnboardingItemModel({
    required super.image,
    required super.title,
    required super.description,
  });

  factory OnboardingItemModel.fromJson(Map<String, dynamic> json) =>
      OnboardingItemModel(
        image: json['image'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
      );
}
