import '../../../../core/constants/asset_constants.dart';
import '../../domain/entities/onboarding_item.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../models/onboarding_item_model.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl();

  @override
  Future<List<OnboardingItem>> getItems() async => const [
    OnboardingItemModel(
      image: AssetConstants.onboardingScreen3,
      title: 'Hygienic & Safe Care',
      description: 'Trained experts with safe, hygienic kits.',
    ),
    OnboardingItemModel(
      image: AssetConstants.onboardingScreen1,
      title: 'Nova Beauty',
      description: 'Salon feel at home with verified experts.',
    ),
    OnboardingItemModel(
      image: AssetConstants.onboardingScreen2,
      title: 'Home Beauty Services',
      description: 'Professional beauty care at your doorstep.',
    ),
  ];
}
