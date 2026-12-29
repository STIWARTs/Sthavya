/// Replace any of these with `--dart-define` when you host your own tiles,
/// geocoder or router. The defaults are public demo endpoints, not a
/// production quota.
abstract final class MapConfig {
  static const lightStyleUrl = String.fromEnvironment(
    'MAP_STYLE_LIGHT_URL',
    defaultValue: 'https://tiles.openfreemap.org/styles/liberty',
  );

  static const darkStyleUrl = String.fromEnvironment(
    'MAP_STYLE_DARK_URL',
    defaultValue: 'https://tiles.openfreemap.org/styles/dark',
  );

  static const mutedStyleUrl = String.fromEnvironment(
    'MAP_STYLE_MUTED_URL',
    defaultValue: 'https://tiles.openfreemap.org/styles/positron',
  );

  static const terrainTileJsonUrl = String.fromEnvironment(
    'MAP_TERRAIN_TILEJSON_URL',
    defaultValue: 'https://tiles.mapterhorn.com/tilejson.json',
  );

  static const geocodingBaseUrl = String.fromEnvironment(
    'GEOCODING_BASE_URL',
    defaultValue: 'https://nominatim.openstreetmap.org',
  );

  static const routingBaseUrl = String.fromEnvironment(
    'ROUTING_BASE_URL',
    defaultValue: 'https://router.project-osrm.org',
  );

  static const geocodingUserAgent = String.fromEnvironment(
    'GEOCODING_USER_AGENT',
    defaultValue: 'sthavya-mobile/1.0 (Raipur demo)',
  );
}

enum MapStyleChoice { streets, dark, muted }

String mapStyleUrl(MapStyleChoice choice) => switch (choice) {
  MapStyleChoice.streets => MapConfig.lightStyleUrl,
  MapStyleChoice.dark => MapConfig.darkStyleUrl,
  MapStyleChoice.muted => MapConfig.mutedStyleUrl,
};
