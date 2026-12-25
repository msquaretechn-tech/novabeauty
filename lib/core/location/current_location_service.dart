import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resolved GPS position and formatted human-readable address.
class CurrentLocationInfo {
  final String shortTitle;
  final String fullAddress;
  final String city;
  final double latitude;
  final double longitude;

  const CurrentLocationInfo({
    required this.shortTitle,
    required this.fullAddress,
    required this.city,
    required this.latitude,
    required this.longitude,
  });
}

typedef CurrentLocationFetcher =
    Future<CurrentLocationInfo?> Function({bool forceRefresh});

/// Fetches and caches the device's live GPS location and reverse-geocoded address.
class CurrentLocationService {
  CurrentLocationService._();

  static const _prefOverrideKey = 'nb_use_saved_address_override';
  static const _prefSelectedCityKey = 'nb_selected_city';
  static const _prefSelectedLatKey = 'nb_selected_lat';
  static const _prefSelectedLngKey = 'nb_selected_lng';
  static const _prefSelectedTitleKey = 'nb_selected_title';
  static const _prefSelectedAddressKey = 'nb_selected_address';

  static CurrentLocationInfo? cached;

  /// When true, the user explicitly picked a saved address or city instead of live GPS.
  static bool useSavedAddressOverride = false;

  /// Persisted city selected manually by the user (survives refresh & restart).
  static String? selectedCity;

  /// Optional test hook to stub GPS resolution without platform channels.
  static CurrentLocationFetcher? testFetcher;

  static void resetForTest() {
    cached = null;
    useSavedAddressOverride = false;
    selectedCity = null;
    testFetcher = null;
  }

  /// Restores the user's persisted manual city/address selection on app startup.
  static Future<void> loadSavedSelection() async {
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final override = prefs.getBool(_prefOverrideKey) ?? false;
      final savedCity = prefs.getString(_prefSelectedCityKey)?.trim();
      useSavedAddressOverride = override;
      selectedCity = (savedCity != null && savedCity.isNotEmpty)
          ? savedCity
          : null;

      if (override && selectedCity != null) {
        final lat = prefs.getDouble(_prefSelectedLatKey);
        final lng = prefs.getDouble(_prefSelectedLngKey);
        final fallback = _knownCityCoords[selectedCity!.toLowerCase()];
        final resolvedLat = lat ?? fallback?.$1;
        final resolvedLng = lng ?? fallback?.$2;
        if (resolvedLat != null && resolvedLng != null) {
          final title =
              prefs.getString(_prefSelectedTitleKey)?.trim() ?? selectedCity!;
          final address =
              prefs.getString(_prefSelectedAddressKey)?.trim() ?? selectedCity!;
          cached = CurrentLocationInfo(
            shortTitle: title.isNotEmpty ? title : selectedCity!,
            fullAddress: address.isNotEmpty ? address : selectedCity!,
            city: selectedCity!,
            latitude: resolvedLat,
            longitude: resolvedLng,
          );
        }
      }
    } catch (_) {}
  }

  /// Persists an explicit manual city/pin selection so refresh & app restart
  /// keep it instead of snapping back to live GPS.
  static Future<void> setManualSelection({
    required String city,
    String? shortTitle,
    String? fullAddress,
    double? latitude,
    double? longitude,
  }) async {
    final trimmed = city.trim();
    useSavedAddressOverride = true;
    selectedCity = trimmed.isNotEmpty ? trimmed : null;

    if (latitude != null && longitude != null) {
      final title = (shortTitle?.trim().isNotEmpty == true)
          ? shortTitle!.trim()
          : (trimmed.isNotEmpty ? trimmed : 'Selected Location');
      final addr = (fullAddress?.trim().isNotEmpty == true)
          ? fullAddress!.trim()
          : title;
      cached = CurrentLocationInfo(
        shortTitle: title,
        fullAddress: addr,
        city: trimmed,
        latitude: latitude,
        longitude: longitude,
      );
    }

    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefOverrideKey, true);
      if (trimmed.isNotEmpty) {
        await prefs.setString(_prefSelectedCityKey, trimmed);
      } else {
        await prefs.remove(_prefSelectedCityKey);
      }
      if (shortTitle != null && shortTitle.trim().isNotEmpty) {
        await prefs.setString(_prefSelectedTitleKey, shortTitle.trim());
      } else {
        await prefs.remove(_prefSelectedTitleKey);
      }
      if (fullAddress != null && fullAddress.trim().isNotEmpty) {
        await prefs.setString(_prefSelectedAddressKey, fullAddress.trim());
      } else {
        await prefs.remove(_prefSelectedAddressKey);
      }
      if (latitude != null && longitude != null) {
        await prefs.setDouble(_prefSelectedLatKey, latitude);
        await prefs.setDouble(_prefSelectedLngKey, longitude);
      } else {
        await prefs.remove(_prefSelectedLatKey);
        await prefs.remove(_prefSelectedLngKey);
      }
    } catch (_) {}
  }

  /// Switches back to automatic live GPS mode and clears any persisted manual choice.
  static Future<void> clearManualOverride() async {
    useSavedAddressOverride = false;
    selectedCity = null;
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefOverrideKey, false);
      await prefs.remove(_prefSelectedCityKey);
      await prefs.remove(_prefSelectedTitleKey);
      await prefs.remove(_prefSelectedAddressKey);
      await prefs.remove(_prefSelectedLatKey);
      await prefs.remove(_prefSelectedLngKey);
    } catch (_) {}
  }

  /// Resolves the device's current GPS address, or returns `null` if permissions
  /// are denied, location services are disabled, or the platform channel fails.
  static Future<CurrentLocationInfo?> fetchCurrentLocation({
    bool forceRefresh = false,
  }) async {
    if (testFetcher != null) {
      final result = await testFetcher!(forceRefresh: forceRefresh);
      if (result != null) cached = result;
      return result;
    }

    if (!forceRefresh && cached != null) {
      return cached;
    }

    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return null;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      Position? pos;
      if (serviceEnabled) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 6),
            ),
          );
        } catch (_) {
          pos = await Geolocator.getLastKnownPosition();
        }
      } else {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) return null;

      String city = '';
      String shortTitle = '';
      String fullAddress = '';

      try {
        final placemarks = await Geocoding()
            .placemarkFromCoordinates(pos.latitude, pos.longitude)
            .timeout(const Duration(seconds: 5));

        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final resolved = formatPlacemark(p);
          shortTitle = resolved.shortTitle;
          fullAddress = resolved.fullAddress;
          city = resolved.city;
        }
      } catch (_) {}

      if (shortTitle.isEmpty) {
        shortTitle = 'Current Location';
      }
      if (fullAddress.isEmpty) {
        fullAddress =
            '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      }

      final info = CurrentLocationInfo(
        shortTitle: shortTitle,
        fullAddress: fullAddress,
        city: city,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      cached = info;
      return info;
    } catch (_) {
      return null;
    }
  }

  /// Resolves a human-readable address & city for user-selected coordinates
  /// (e.g. when tapping a new pin on the map) and updates [cached].
  static Future<CurrentLocationInfo> resolveCoordinates(
    double latitude,
    double longitude,
  ) async {
    var shortTitle = 'Selected Location';
    var fullAddress =
        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    var city = '';

    try {
      final placemarks = await Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 6));
      if (placemarks.isNotEmpty) {
        final formatted = formatPlacemark(placemarks.first);
        shortTitle = formatted.shortTitle;
        fullAddress = formatted.fullAddress;
        city = formatted.city;
      }
    } catch (_) {}

    final info = CurrentLocationInfo(
      shortTitle: shortTitle,
      fullAddress: fullAddress,
      city: city,
      latitude: latitude,
      longitude: longitude,
    );
    cached = info;
    return info;
  }

  static const Map<String, (double, double)> _knownCityCoords = {
    'ahmedabad': (23.0225, 72.5714),
    'bhind': (26.5649, 78.7869),
    'etawah': (26.7856, 79.0158),
    'lucknow': (26.8467, 80.9462),
    'meerut': (28.9845, 77.7064),
    'noida': (28.5355, 77.3910),
    'delhi': (28.6139, 77.2090),
    'new delhi': (28.6139, 77.2090),
  };

  /// Updates [cached] to the coordinates and name of a user-selected [cityName]
  /// so the map preview centers on that city instead of the previous GPS pin.
  static Future<CurrentLocationInfo?> selectCity(String cityName) async {
    final trimmed = cityName.trim();
    if (trimmed.isEmpty) return null;

    double? lat;
    double? lng;
    try {
      final locations = await Geocoding()
          .locationFromAddress('$trimmed, India')
          .timeout(const Duration(seconds: 5));
      if (locations.isNotEmpty) {
        lat = locations.first.latitude;
        lng = locations.first.longitude;
      }
    } catch (_) {}

    if (lat == null || lng == null) {
      final fallback = _knownCityCoords[trimmed.toLowerCase()];
      if (fallback != null) {
        lat = fallback.$1;
        lng = fallback.$2;
      }
    }

    if (lat == null || lng == null) return null;

    final info = CurrentLocationInfo(
      shortTitle: trimmed,
      fullAddress: trimmed,
      city: trimmed,
      latitude: lat,
      longitude: lng,
    );
    cached = info;
    return info;
  }

  /// Formats a [Placemark] into a concise [shortTitle], [fullAddress], and [city].
  static ({String shortTitle, String fullAddress, String city}) formatPlacemark(
    Placemark p,
  ) {
    final city = [
      p.locality,
      p.subAdministrativeArea,
      p.administrativeArea,
    ].map((e) => e?.trim() ?? '').firstWhere((e) => e.isNotEmpty, orElse: () => '');

    final rawTitleParts = [
      p.name,
      p.subLocality,
      p.thoroughfare,
    ].map((e) => e?.trim() ?? '').where((e) => e.isNotEmpty).toList();

    final rawAllParts = [
      p.name,
      p.street,
      p.subLocality,
      p.thoroughfare,
      p.locality,
      p.administrativeArea,
      p.postalCode,
    ].map((e) => e?.trim() ?? '').where((e) => e.isNotEmpty).toList();

    final dedupedTitle = _dedupeParts(rawTitleParts);
    final dedupedAll = _dedupeParts(rawAllParts);

    final shortTitle = dedupedTitle.isNotEmpty
        ? dedupedTitle.take(2).join(', ')
        : (city.isNotEmpty ? city : 'Current Location');

    final fullAddress = dedupedAll.isNotEmpty ? dedupedAll.join(', ') : shortTitle;

    return (shortTitle: shortTitle, fullAddress: fullAddress, city: city);
  }

  static List<String> _dedupeParts(List<String> parts) {
    final result = <String>[];
    for (final part in parts) {
      final lower = part.toLowerCase();
      final alreadyIncluded = result.any(
        (existing) =>
            existing.toLowerCase() == lower ||
            existing.toLowerCase().contains(lower),
      );
      if (!alreadyIncluded) {
        result.add(part);
      }
    }
    return result;
  }
}
