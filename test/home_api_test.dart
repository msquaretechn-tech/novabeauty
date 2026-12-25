import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/home/data/repositories/home_repository_impl.dart';

class _MockHomeApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path,
    Map<String, dynamic>? query,
  ) onGet;

  _MockHomeApiClient(this.onGet);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) => onGet(path, query);

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'HomeRepositoryImpl.getHome integrates /api/v1/home?city=Lucknow response',
    () async {
      String? calledPath;
      Map<String, dynamic>? calledQuery;

      final client = _MockHomeApiClient((path, query) async {
        calledPath = path;
        calledQuery = query;
        return {
          'success': true,
          'type': 'service',
          'location': {
            'city': 'Lucknow',
            'service_available': true,
            'nearby_beauticians_count': 1,
            'message': null,
          },
          'header_badges': {
            'unread_notifications_count': 3,
            'cart_count': 2,
          },
          'service_categories': [
            {
              'id': 19,
              'name': 'Pankaj Category',
              'image':
                  'https://novabeauty.org.in/Beautician/Source/admin/uploads/category/cat1.png',
              'sort_order': 0,
            },
            {
              'id': 10,
              'name': 'FACIAL',
              'image':
                  'https://novabeauty.org.in/Beautician/Source/admin/uploads/category/cat2.png',
              'sort_order': 1,
            },
          ],
          'banners': {
            'top': [
              {
                'id': 5,
                'title': 'Nova Beauty',
                'image':
                    'https://novabeauty.org.in/Beautician/Source/admin/uploads/banner/top.jpg',
                'position': 'top',
                'sort_order': 1,
                'link': '../source/banner-detail.php',
              },
            ],
            'middle': [
              {
                'id': 6,
                'title': 'Mid Offer',
                'image': 'https://example.com/mid.jpg',
                'position': 'middle',
                'sort_order': 1,
              },
            ],
            'bottom': [
              {
                'id': 7,
                'title': 'Bottom Offer',
                'image': 'https://example.com/bottom.jpg',
                'position': 'bottom',
                'sort_order': 1,
              },
            ],
            'all': [],
          },
          'category_services': [
            {
              'category_id': 12,
              'category_name': 'PACKAGES',
              'category_image': 'https://example.com/pkg.png',
              'services': [
                {
                  'id': 363,
                  'name': 'Korean Glow Special',
                  'price': 4592,
                  'duration': '3 hrs 40 mins',
                  'category': 'PACKAGES',
                  'image': 'service_new_1792056026_6ad09adab8eb5.png',
                  'offer_percentage': 20,
                  'offer_text': null,
                },
              ],
            },
          ],
          'nearby_services': [
            {
              'id': 10,
              'name': 'BASIC EYE MAKEUP',
              'price': 539,
              'duration': '25 mins',
              'category': 'MAKE-UP',
              'image': 'service_new_1784286312_6a5a0c6824ad6.jpg',
              'offer_percentage': 0,
              'offer_text': 'special',
              'available_in_city': true,
            },
          ],
        };
      });

      final repo = HomeRepositoryImpl(apiClient: client);
      final home = await repo.getHome(city: 'Lucknow');

      expect(calledPath, ApiEndpoints.home);
      expect(calledQuery, {'city': 'Lucknow'});
      expect(home.location, 'Lucknow');
      expect(home.serviceAvailable, isTrue);
      expect(home.nearbyBeauticiansCount, 1);
      expect(home.unreadNotificationsCount, 3);
      expect(home.cartCount, 2);

      expect(home.categories.length, 2);
      expect(home.categories.first.name, 'Pankaj Category');

      expect(home.banners.length, 1);
      expect(home.banners.first.id, 5);
      expect(home.middleBanners.length, 1);
      expect(home.middleBanners.first.id, 6);
      expect(home.bottomBanners.length, 1);
      expect(home.bottomBanners.first.id, 7);

      expect(home.featuredSections.length, 1);
      final pkg = home.featuredSections.first;
      expect(pkg.displayTitle, 'Packages');
      expect(pkg.items.length, 1);
      expect(pkg.items.first.id, '363');
      expect(pkg.items.first.durationMinutes, 220);
      expect(pkg.items.first.badge, '20% OFF');
      expect(pkg.items.first.originalPrice, 5740);
      expect(
        pkg.items.first.image,
        '${ApiEndpoints.serviceImageBaseUrl}service_new_1792056026_6ad09adab8eb5.png',
      );

      expect(home.nearby.length, 1);
      expect(home.nearby.first.id, '10');
      expect(home.nearby.first.durationMinutes, 25);
      expect(home.nearby.first.price, 539);
      expect(home.nearby.first.offerText, 'special');
      expect(
        home.nearby.first.image,
        '${ApiEndpoints.serviceImageBaseUrl}service_new_1784286312_6a5a0c6824ad6.jpg',
      );
    },
  );
}
