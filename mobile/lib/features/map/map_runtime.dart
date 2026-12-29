import 'dart:io';

/// Native MapLibre is off during `flutter test` so widget tests do not spin
/// a platform view. Pass `--dart-define=STHAVYA_NATIVE_MAP=true` to force it.
bool get sthavyaNativeMapEnabled {
  const forced = String.fromEnvironment('STHAVYA_NATIVE_MAP');
  if (forced == 'true') return true;
  if (forced == 'false') return false;
  return Platform.environment['FLUTTER_TEST'] != 'true';
}
