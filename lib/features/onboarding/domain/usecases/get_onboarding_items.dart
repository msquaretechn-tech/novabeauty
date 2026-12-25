import '../entities/onboarding_item.dart';
import '../repositories/onboarding_repository.dart';

class GetOnboardingItems {
  final OnboardingRepository _repository;

  const GetOnboardingItems(this._repository);

  Future<List<OnboardingItem>> call() => _repository.getItems();
}
