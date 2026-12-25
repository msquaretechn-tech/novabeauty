import '../entities/offers_content.dart';

abstract class OffersRepository {
  Future<OffersContent> getOffers();
}
