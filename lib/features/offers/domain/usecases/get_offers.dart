import '../entities/offers_content.dart';
import '../repositories/offers_repository.dart';

class GetOffers {
  final OffersRepository _repository;

  const GetOffers(this._repository);

  Future<OffersContent> call() => _repository.getOffers();
}
