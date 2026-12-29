import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';

enum LocationAccess {
  unknown,
  requesting,
  ready,
  denied,
  deniedForever,
  serviceDisabled,
  unavailable,
}

class LocationController extends ChangeNotifier {
  LocationFix? fix;
  LocationAccess status = LocationAccess.unknown;
  String? message;
  bool tracking = false;
  StreamSubscription<Position>? _subscription;

  Future<LocationFix?> requestFix() async {
    if (!sthavyaNativeMapEnabled) {
      status = LocationAccess.unavailable;
      message = 'This run does not read device location.';
      notifyListeners();
      return null;
    }
    status = LocationAccess.requesting;
    message = null;
    notifyListeners();
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        status = LocationAccess.serviceDisabled;
        message = 'Location services are turned off.';
        notifyListeners();
        return null;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        status = LocationAccess.deniedForever;
        message = 'Location permission is permanently denied.';
        notifyListeners();
        return null;
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        status = LocationAccess.denied;
        message = 'Location permission was denied.';
        notifyListeners();
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      fix = LocationFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        heading: position.heading >= 0 ? position.heading : null,
        speedMps: position.speed >= 0 ? position.speed : null,
      );
      status = LocationAccess.ready;
      message = null;
      notifyListeners();
      return fix;
    } on TimeoutException {
      status = LocationAccess.unavailable;
      message = 'Timed out waiting for a GPS fix.';
      notifyListeners();
      return null;
    } catch (error) {
      status = LocationAccess.unavailable;
      message = 'Location is unavailable. $error';
      notifyListeners();
      return null;
    }
  }

  Future<void> startTracking() async {
    if (fix == null) {
      final current = await requestFix();
      if (current == null) return;
    }
    await _subscription?.cancel();
    tracking = true;
    _subscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 15,
          ),
        ).listen(
          (position) {
            fix = LocationFix(
              latitude: position.latitude,
              longitude: position.longitude,
              accuracyMeters: position.accuracy,
              heading: position.heading >= 0 ? position.heading : null,
              speedMps: position.speed >= 0 ? position.speed : null,
            );
            status = LocationAccess.ready;
            notifyListeners();
          },
          onError: (Object error) {
            message = 'Location updates stopped. $error';
            notifyListeners();
          },
        );
    notifyListeners();
  }

  Future<void> stopTracking() async {
    await _subscription?.cancel();
    _subscription = null;
    if (!tracking) return;
    tracking = false;
    notifyListeners();
  }

  Future<void> openSettings() => Geolocator.openAppSettings();

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
