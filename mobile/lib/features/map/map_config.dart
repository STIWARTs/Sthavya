/// Replace any of these with `--dart-define` when you host your own tiles,
/// geocoder or router. The defaults are public demo endpoints, not a
/// production quota.
abstract final class MapConfig {
  static const lightStyleUrl = String.fromEnvironment(
    'MAP_STYLE_LIGHT_URL',
    defaultValue: 'assets/map/sthavya_light.json',
  );

  static const threeDStyleUrl = String.fromEnvironment(
    'MAP_STYLE_3D_URL',
    defaultValue: 'assets/map/sthavya_3d.json',
  );

  static const darkStyleUrl = String.fromEnvironment(
    'MAP_STYLE_DARK_URL',
    defaultValue: 'assets/map/sthavya_dark.json',
  );

  static const mutedStyleUrl = String.fromEnvironment(
    'MAP_STYLE_MUTED_URL',
    defaultValue: 'assets/map/sthavya_light.json',
  );

  static const satelliteTileUrl = String.fromEnvironment(
    'MAP_SATELLITE_TILE_URL',
    defaultValue:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
  );

  static const osmTileUrl = String.fromEnvironment(
    'MAP_OSM_TILE_URL',
    defaultValue:
        'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
  );

  static const String osmStyleJson = '''
{
  "version": 8,
  "name": "STHAVYA Street Map",
  "sources": {
    "osm": {
      "type": "raster",
      "tiles": [
        "$osmTileUrl"
      ],
      "tileSize": 256,
      "attribution": "© OpenStreetMap contributors © CARTO"
    }
  },
  "layers": [
    {
      "id": "osm-layer",
      "type": "raster",
      "source": "osm",
      "minzoom": 0,
      "maxzoom": 19
    }
  ]
}
''';

  static const String satelliteStyleJson = '''
{
  "version": 8,
  "name": "STHAVYA Satellite",
  "sources": {
    "satellite": {
      "type": "raster",
      "tiles": [
        "$satelliteTileUrl"
      ],
      "tileSize": 256,
      "attribution": "Tiles © Esri"
    }
  },
  "layers": [
    {
      "id": "satellite-layer",
      "type": "raster",
      "source": "satellite",
      "minzoom": 0,
      "maxzoom": 19
    }
  ]
}
''';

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

enum MapStyleChoice { streets, dark, muted, satellite, osm }

String mapStyleUrl(MapStyleChoice choice) => switch (choice) {
  MapStyleChoice.streets => MapConfig.lightStyleUrl,
  MapStyleChoice.dark => MapConfig.darkStyleUrl,
  MapStyleChoice.muted => MapConfig.mutedStyleUrl,
  MapStyleChoice.satellite => MapConfig.satelliteStyleJson,
  MapStyleChoice.osm => MapConfig.osmStyleJson,
};
