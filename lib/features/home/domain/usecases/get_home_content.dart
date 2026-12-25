import '../entities/home_content.dart';
import '../entities/promotional_banner.dart';
import '../repositories/home_repository.dart';

class GetHomeContent {
  final HomeRepository _repository;

  const GetHomeContent(this._repository);

  Future<HomeContent> call({String? city}) => _repository.getHome(city: city);
}

class GetPromotionalBanners {
  final HomeRepository _repository;

  const GetPromotionalBanners(this._repository);

  Future<List<PromotionalBanner>> call({String? city}) =>
      _repository.getBanners(city: city);
}

class GetCategories {
  final HomeRepository _repository;

  const GetCategories(this._repository);

  Future<List<ServiceCategory>> call({String? city}) =>
      _repository.getCategories(city: city);
}
