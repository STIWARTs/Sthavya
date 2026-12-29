import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';

class SavedPlace {
  const SavedPlace({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;
}

class SelectedPlaceStore {
  static const _key = 'sthavya.selected_place.v1';

  Future<SavedPlace?> read() async {
    if (!sthavyaNativeMapEnabled) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final label = json['label'];
      final lat = json['latitude'];
      final lng = json['longitude'];
      if (label is! String || lat is! num || lng is! num) return null;
      return SavedPlace(
        label: label,
        latitude: lat.toDouble(),
        longitude: lng.toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(SavedPlace place) async {
    if (!sthavyaNativeMapEnabled) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'label': place.label,
          'latitude': place.latitude,
          'longitude': place.longitude,
        }),
      );
    } catch (_) {
      // A missing plugin must not block map use.
    }
  }
}
