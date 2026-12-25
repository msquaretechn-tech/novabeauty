import '../entities/service_category_info.dart';
import '../entities/service_item.dart';
import '../repositories/services_repository.dart';

class GetServiceFilters {
  final ServicesRepository _repository;
  const GetServiceFilters(this._repository);
  Future<List<String>> call(String categoryId) =>
      _repository.getFilters(categoryId);
}

class GetServiceCategories {
  final ServicesRepository _repository;
  const GetServiceCategories(this._repository);
  Future<List<ServiceCategoryInfo>> call() => _repository.getCategories();
}

class GetServiceById {
  final ServicesRepository _repository;
  const GetServiceById(this._repository);
  Future<ServiceItem?> call(String id) => _repository.getServiceById(id);
}

class GetServices {
  final ServicesRepository _repository;
  const GetServices(this._repository);
  Future<List<ServiceItem>> call(
    String categoryId, {
    String? city,
    int? page,
    int? limit,
  }) =>
      _repository.getServices(
        categoryId,
        city: city,
        page: page,
        limit: limit,
      );
}
