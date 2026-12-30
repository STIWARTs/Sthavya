import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';

class DemoDestination {
  const DemoDestination({
    required this.id,
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String label;
  final double latitude;
  final double longitude;

  static const List<DemoDestination> raipurSamples = [
    DemoDestination(
      id: 'civil-lines',
      label: 'Civil Lines, Raipur',
      latitude: 21.2414,
      longitude: 81.6487,
    ),
    DemoDestination(
      id: 'pandri',
      label: 'Pandri, Raipur',
      latitude: 21.2514,
      longitude: 81.6525,
    ),
    DemoDestination(
      id: 'telibandha',
      label: 'Telibandha, Raipur',
      latitude: 21.2442,
      longitude: 81.6632,
    ),
    DemoDestination(
      id: 'jaistambh',
      label: 'Jaistambh Chowk',
      latitude: 21.2500,
      longitude: 81.6296,
    ),
    DemoDestination(
      id: 'magneto',
      label: 'Magneto Mall, Raipur',
      latitude: 21.2407,
      longitude: 81.6842,
    ),
  ];
}

class DiscoveryQuery {
  const DiscoveryQuery({
    required this.destinationLabel,
    required this.latitude,
    required this.longitude,
    required this.startAt,
    required this.endAt,
    this.vehicleType = 'SEDAN',
    this.radiusM = 5000,
    this.parkingType,
    this.maxHourlyRatePaise,
    this.sort = 'NEAREST',
  });

  final String destinationLabel;
  final double latitude;
  final double longitude;
  final DateTime startAt;
  final DateTime endAt;
  final String vehicleType;
  final int radiusM;
  final String? parkingType;
  final int? maxHourlyRatePaise;
  final String sort;

  DiscoveryQuery copyWith({
    String? destinationLabel,
    double? latitude,
    double? longitude,
    DateTime? startAt,
    DateTime? endAt,
    String? vehicleType,
    int? radiusM,
    String? Function()? parkingType,
    int? Function()? maxHourlyRatePaise,
    String? sort,
  }) => DiscoveryQuery(
    destinationLabel: destinationLabel ?? this.destinationLabel,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    startAt: startAt ?? this.startAt,
    endAt: endAt ?? this.endAt,
    vehicleType: vehicleType ?? this.vehicleType,
    radiusM: radiusM ?? this.radiusM,
    parkingType: parkingType != null ? parkingType() : this.parkingType,
    maxHourlyRatePaise: maxHourlyRatePaise != null
        ? maxHourlyRatePaise()
        : this.maxHourlyRatePaise,
    sort: sort ?? this.sort,
  );

  int get activeFilterCount {
    var count = 0;
    if (radiusM != 3000) count++;
    if (parkingType != null) count++;
    if (maxHourlyRatePaise != null) count++;
    if (sort != 'NEAREST') count++;
    return count;
  }

  Map<String, String> toQueryParameters() {
    String formatIst(DateTime dt) {
      final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
      String two(int n) => n.toString().padLeft(2, '0');
      return '${ist.year}-${two(ist.month)}-${two(ist.day)}T${two(ist.hour)}:${two(ist.minute)}:00+05:30';
    }

    return {
      'lat': latitude.toString(),
      'lng': longitude.toString(),
      'start_at': formatIst(startAt),
      'end_at': formatIst(endAt),
      'vehicle_type': vehicleType,
      'radius_m': radiusM.toString(),
      'sort': sort,
      'parking_type': ?parkingType,
      if (maxHourlyRatePaise != null)
        'max_hourly_rate_paise': maxHourlyRatePaise!.toString(),
    };
  }
}

class DiscoveryPhoto {
  const DiscoveryPhoto({
    required this.id,
    required this.storagePath,
    required this.displayOrder,
  });

  final String id;
  final String storagePath;
  final int displayOrder;

  factory DiscoveryPhoto.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Photo must be an object.');
    }
    return DiscoveryPhoto(
      id: value['id'] as String,
      storagePath: value['storage_path'] as String,
      displayOrder: value['display_order'] as int,
    );
  }
}

class DiscoveryListing {
  const DiscoveryListing({
    required this.id,
    required this.title,
    required this.locality,
    required this.approxLat,
    required this.approxLng,
    required this.distanceM,
    required this.parkingType,
    required this.lengthM,
    required this.widthM,
    required this.vehicleTypes,
    required this.hourlyRatePaise,
    required this.quoteAmountPaise,
    required this.photos,
    required this.isDemo,
    this.isAvailable = true,
    this.occupiedUntil,
  });

  final String id;
  final String title;
  final String locality;
  final double approxLat;
  final double approxLng;
  final int distanceM;
  final String parkingType;
  final double lengthM;
  final double widthM;
  final List<String> vehicleTypes;
  final int hourlyRatePaise;
  final int quoteAmountPaise;
  final List<DiscoveryPhoto> photos;
  final bool isDemo;
  final bool isAvailable;
  final DateTime? occupiedUntil;

  factory DiscoveryListing.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Discovery listing must be an object.');
    }
    final loc = value['approximate_location'] as Map<String, dynamic>;
    final occRaw = value['occupied_until'];
    return DiscoveryListing(
      id: value['id'] as String,
      title: (value['title'] as String?) ?? 'Parking bay',
      locality: (value['locality'] as String?) ?? 'Raipur',
      approxLat: (loc['latitude'] as num).toDouble(),
      approxLng: (loc['longitude'] as num).toDouble(),
      distanceM: (value['distance_m'] as num).toInt(),
      parkingType: (value['parking_type'] as String?) ?? 'OPEN',
      lengthM: (value['length_m'] as num?)?.toDouble() ?? 0,
      widthM: (value['width_m'] as num?)?.toDouble() ?? 0,
      vehicleTypes: (value['vehicle_types'] as List<dynamic>)
          .cast<String>()
          .toList(growable: false),
      hourlyRatePaise: (value['hourly_rate_paise'] as num).toInt(),
      quoteAmountPaise: (value['quote_amount_paise'] as num).toInt(),
      photos: ((value['photos'] as List<dynamic>?) ?? const [])
          .map(DiscoveryPhoto.fromJson)
          .toList(growable: false),
      isDemo: (value['is_demo'] as bool?) ?? true,
      isAvailable: (value['is_available'] as bool?) ?? true,
      occupiedUntil: occRaw is String ? DateTime.tryParse(occRaw) : null,
    );
  }
}

/// Formats a UTC/ISO instant into readable IST clock time (e.g. `12:00 PM`).
String formatIstClock(DateTime instant) {
  final ist = instant.toUtc().add(const Duration(hours: 5, minutes: 30));
  final hour24 = ist.hour;
  final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
  final min = ist.minute.toString().padLeft(2, '0');
  final ampm = hour24 >= 12 ? 'PM' : 'AM';
  return '$hour12:$min $ampm';
}

class DiscoveryListingDetail {
  const DiscoveryListingDetail({
    required this.id,
    required this.title,
    required this.description,
    required this.locality,
    required this.approxLat,
    required this.approxLng,
    required this.parkingType,
    required this.lengthM,
    required this.widthM,
    required this.hourlyRatePaise,
    required this.minimumMinutes,
    required this.timeZone,
    required this.vehicleTypes,
    required this.hours,
    required this.photos,
    required this.isDemo,
    this.quoteAmountPaise,
    this.isAvailable = true,
    this.occupiedUntil,
  });

  final String id;
  final String title;
  final String description;
  final String locality;
  final double approxLat;
  final double approxLng;
  final String parkingType;
  final double lengthM;
  final double widthM;
  final int hourlyRatePaise;
  final int minimumMinutes;
  final String timeZone;
  final int? quoteAmountPaise;
  final List<String> vehicleTypes;
  final List<ListingOperatingHours> hours;
  final List<DiscoveryPhoto> photos;
  final bool isDemo;
  final bool isAvailable;
  final DateTime? occupiedUntil;

  factory DiscoveryListingDetail.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Listing detail must be an object.');
    }
    final loc = value['approximate_location'] as Map<String, dynamic>;
    final occRaw = value['occupied_until'];
    return DiscoveryListingDetail(
      id: value['id'] as String,
      title: (value['title'] as String?) ?? 'Parking bay',
      description: (value['description'] as String?) ?? '',
      locality: (value['locality'] as String?) ?? 'Raipur',
      approxLat: (loc['latitude'] as num).toDouble(),
      approxLng: (loc['longitude'] as num).toDouble(),
      parkingType: (value['parking_type'] as String?) ?? 'OPEN',
      lengthM: (value['length_m'] as num?)?.toDouble() ?? 0,
      widthM: (value['width_m'] as num?)?.toDouble() ?? 0,
      hourlyRatePaise: (value['hourly_rate_paise'] as num).toInt(),
      minimumMinutes: (value['minimum_minutes'] as num?)?.toInt() ?? 60,
      timeZone: (value['time_zone'] as String?) ?? 'Asia/Kolkata',
      quoteAmountPaise: (value['quote_amount_paise'] as num?)?.toInt(),
      vehicleTypes: (value['vehicle_types'] as List<dynamic>)
          .cast<String>()
          .toList(growable: false),
      hours: ((value['hours'] as List<dynamic>?) ?? const [])
          .map(ListingOperatingHours.fromJson)
          .toList(growable: false),
      photos: ((value['photos'] as List<dynamic>?) ?? const [])
          .map(DiscoveryPhoto.fromJson)
          .toList(growable: false),
      isDemo: (value['is_demo'] as bool?) ?? true,
      isAvailable: (value['is_available'] as bool?) ?? true,
      occupiedUntil: occRaw is String ? DateTime.tryParse(occRaw) : null,
    );
  }
}
