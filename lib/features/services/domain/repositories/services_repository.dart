import '../entities/service_category_info.dart';
import '../entities/service_item.dart';

abstract class ServicesRepository {
  /// Filter chips for a category, including the leading "All" chip.
  Future<List<String>> getFilters(String categoryId);

  Future<List<ServiceItem>> getServices(
    String categoryId, {
    String? city,
    int? page,
    int? limit,
  });

  Future<ServiceItem?> getServiceById(String id);

  Future<List<ServiceItem>> getAllServices({
    String? category,
    String? city,
    String? search,
    int? page,
    int? limit,
  });

  Future<List<ServiceCategoryInfo>> getCategories();
}
