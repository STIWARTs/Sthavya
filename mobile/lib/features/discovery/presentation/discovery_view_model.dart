import 'package:flutter/foundation.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

class DiscoveryViewModel extends ChangeNotifier {
  DiscoveryViewModel(this._repository)
    : query = DiscoveryQuery(
        destinationLabel: '',
        latitude: DemoDestination.raipurSamples.first.latitude,
        longitude: DemoDestination.raipurSamples.first.longitude,
        startAt: _defaultStart(),
        endAt: _defaultStart().add(const Duration(hours: 2)),
      );

  final DiscoveryRepository _repository;
  DiscoveryQuery query;
  List<DiscoveryListing> results = const [];
  bool isLoading = false;
  bool isMapView = true;
  String? selectedListingId;
  String? errorMessage;
  bool hasSearched = false;

  static DateTime _defaultStart() {
    final now = DateTime.now().add(const Duration(days: 1));
    return DateTime(now.year, now.month, now.day, 10, 0);
  }

  void setMapView(bool mapView) {
    if (isMapView == mapView) return;
    isMapView = mapView;
    notifyListeners();
  }

  void selectListing(String? id) {
    selectedListingId = id;
    notifyListeners();
  }

  void selectDestination(DemoDestination destination) {
    query = query.copyWith(
      destinationLabel: destination.label,
      latitude: destination.latitude,
      longitude: destination.longitude,
    );
    notifyListeners();
  }

  void selectLocation(double latitude, double longitude) {
    selectPlace(
      'Pin (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})',
      latitude,
      longitude,
    );
  }

  void selectPlace(String label, double latitude, double longitude) {
    query = query.copyWith(
      destinationLabel: label,
      latitude: latitude,
      longitude: longitude,
    );
    notifyListeners();
  }

  void clearDestinationLabel() {
    query = query.copyWith(destinationLabel: '');
    notifyListeners();
  }

  void updateTimeWindow(DateTime startAt, DateTime endAt) {
    query = query.copyWith(startAt: startAt, endAt: endAt);
    notifyListeners();
  }

  void updateVehicleType(String vehicleType) {
    query = query.copyWith(vehicleType: vehicleType);
    notifyListeners();
  }

  void updateFilters({
    int? radiusM,
    String? Function()? parkingType,
    int? Function()? maxHourlyRatePaise,
    String? sort,
  }) {
    query = query.copyWith(
      radiusM: radiusM,
      parkingType: parkingType,
      maxHourlyRatePaise: maxHourlyRatePaise,
      sort: sort,
    );
    notifyListeners();
  }

  Future<void> search() async {
    isLoading = true;
    hasSearched = true;
    errorMessage = null;
    notifyListeners();
    try {
      results = await _repository.searchListings(query);
      if (results.isNotEmpty &&
          !results.any((r) => r.id == selectedListingId)) {
        selectedListingId = results.first.id;
      }
    } catch (error) {
      errorMessage = error.toString();
      results = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
