import '../entities/city_item.dart';
import '../entities/home_content.dart';
import '../entities/promotional_banner.dart';

abstract class HomeRepository {
  Future<HomeContent> getHome({String? city});
  Future<List<PromotionalBanner>> getBanners({String? city});
  Future<List<ServiceCategory>> getCategories({String? city});
  Future<List<CityItem>> getCities();
}
