/// Map tile provider configuration.
///
/// Defaults to free OpenStreetMap tiles. To upgrade to a hosted provider
/// (e.g. MapTiler or Geoapify) when traffic scales, either:
/// 1. Pass `--dart-define=MAP_TILE_URL=...` at build time, or
/// 2. Change [provider] and set [apiKey] below.
enum MapTileProviderType {
  openStreetMap,
  mapTiler,
  geoapify,
  custom,
}

class MapConfig {
  MapConfig._();

  static const MapTileProviderType provider = MapTileProviderType.openStreetMap;

  /// Optional API key when upgrading to [MapTileProviderType.mapTiler] or
  /// [MapTileProviderType.geoapify].
  static const String apiKey = String.fromEnvironment('MAP_API_KEY');

  /// Optional full tile URL override via `--dart-define=MAP_TILE_URL=...`.
  static const String customTileUrl = String.fromEnvironment('MAP_TILE_URL');

  /// Required by OpenStreetMap's tile usage policy.
  static const String userAgentPackageName = 'com.novabeauty.app';

  static String get tileUrlTemplate {
    if (customTileUrl.isNotEmpty) return customTileUrl;
    return switch (provider) {
      MapTileProviderType.openStreetMap =>
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      MapTileProviderType.mapTiler =>
        'https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=$apiKey',
      MapTileProviderType.geoapify =>
        'https://maps.geoapify.com/v1/tile/osm-bright/{z}/{x}/{y}.png?apiKey=$apiKey',
      MapTileProviderType.custom =>
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    };
  }
}
