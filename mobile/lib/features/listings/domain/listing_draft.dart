class ListingOperatingHours {
  const ListingOperatingHours({
    required this.weekday,
    required this.opensAt,
    required this.closesAt,
  });

  final int weekday;
  final String opensAt;
  final String closesAt;

  factory ListingOperatingHours.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Listing hours must be an object.');
    }
    final weekday = value['weekday'];
    final opensAt = value['opens_at'];
    final closesAt = value['closes_at'];
    if (weekday is! int || opensAt is! String || closesAt is! String) {
      throw const FormatException('Listing hours are incomplete.');
    }
    return ListingOperatingHours(
      weekday: weekday,
      opensAt: opensAt,
      closesAt: closesAt,
    );
  }

  Map<String, Object> toJson() => {
    'weekday': weekday,
    'opens_at': opensAt,
    'closes_at': closesAt,
  };
}

class ListingPhoto {
  const ListingPhoto({
    required this.id,
    required this.listingId,
    required this.storagePath,
    required this.displayOrder,
  });

  final String id;
  final String listingId;
  final String storagePath;
  final int displayOrder;

  factory ListingPhoto.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Listing photo must be an object.');
    }
    final id = value['id'];
    final listingId = value['listing_id'];
    final storagePath = value['storage_path'];
    final displayOrder = value['display_order'];
    if (id is! String ||
        listingId is! String ||
        storagePath is! String ||
        displayOrder is! int) {
      throw const FormatException('Listing photo is incomplete.');
    }
    return ListingPhoto(
      id: id,
      listingId: listingId,
      storagePath: storagePath,
      displayOrder: displayOrder,
    );
  }
}

class ListingDocument {
  const ListingDocument({
    required this.id,
    required this.listingId,
    required this.storagePath,
    required this.documentType,
    required this.reviewStatus,
  });

  final String id;
  final String listingId;
  final String storagePath;
  final String documentType;
  final String reviewStatus;

  factory ListingDocument.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Listing document must be an object.');
    }
    final id = value['id'];
    final listingId = value['listing_id'];
    final storagePath = value['storage_path'];
    final documentType = value['document_type'];
    final reviewStatus = value['review_status'];
    if (id is! String ||
        listingId is! String ||
        storagePath is! String ||
        documentType is! String ||
        reviewStatus is! String) {
      throw const FormatException('Listing document is incomplete.');
    }
    return ListingDocument(
      id: id,
      listingId: listingId,
      storagePath: storagePath,
      documentType: documentType,
      reviewStatus: reviewStatus,
    );
  }
}

class ListingDraft {
  const ListingDraft({
    required this.id,
    required this.status,
    required this.isDemo,
    required this.minimumMinutes,
    required this.timeZone,
    required this.vehicleTypes,
    required this.hours,
    this.photos = const [],
    this.documents = const [],
    this.authorityDeclaredAt,
    this.title,
    this.description,
    this.addressPrivate,
    this.locality,
    this.latitude,
    this.longitude,
    this.accessInstructions,
    this.parkingType,
    this.lengthM,
    this.widthM,
    this.hourlyRatePaise,
    this.reviewNote,
  });

  final String id;
  final String status;
  final bool isDemo;
  final int minimumMinutes;
  final String timeZone;
  final List<String> vehicleTypes;
  final List<ListingOperatingHours> hours;
  final List<ListingPhoto> photos;
  final List<ListingDocument> documents;
  final String? authorityDeclaredAt;
  final String? title;
  final String? description;
  final String? addressPrivate;
  final String? locality;
  final double? latitude;
  final double? longitude;
  final String? accessInstructions;
  final String? parkingType;
  final double? lengthM;
  final double? widthM;
  final int? hourlyRatePaise;
  final String? reviewNote;

  factory ListingDraft.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Listing response must be an object.');
    }

    final id = value['id'];
    final status = value['status'];
    final isDemo = value['is_demo'];
    final minimumMinutes = value['minimum_minutes'];
    final timeZone = value['time_zone'];
    if (id is! String ||
        status is! String ||
        isDemo is! bool ||
        minimumMinutes is! int ||
        timeZone is! String) {
      throw const FormatException(
        'Listing response is missing required fields.',
      );
    }

    final vehicleTypesValue = value['vehicle_types'];
    final hoursValue = value['hours'];
    if (vehicleTypesValue is! List || hoursValue is! List) {
      throw const FormatException('Listing response has invalid schedules.');
    }
    final vehicleTypes = <String>[];
    for (final vehicle in vehicleTypesValue) {
      if (vehicle is! String) {
        throw const FormatException('Listing vehicle type must be text.');
      }
      vehicleTypes.add(vehicle);
    }

    final photosValue = value['photos'];
    final documentsValue = value['documents'];
    final photos = photosValue is List
        ? photosValue.map(ListingPhoto.fromJson).toList(growable: false)
        : const <ListingPhoto>[];
    final documents = documentsValue is List
        ? documentsValue.map(ListingDocument.fromJson).toList(growable: false)
        : const <ListingDocument>[];

    return ListingDraft(
      id: id,
      status: status,
      isDemo: isDemo,
      minimumMinutes: minimumMinutes,
      timeZone: timeZone,
      authorityDeclaredAt: _optionalString(value, 'authority_declared_at'),
      title: _optionalString(value, 'title'),
      description: _optionalString(value, 'description'),
      addressPrivate: _optionalString(value, 'address_private'),
      locality: _optionalString(value, 'locality'),
      latitude: _optionalDouble(value, 'latitude'),
      longitude: _optionalDouble(value, 'longitude'),
      accessInstructions: _optionalString(value, 'access_instructions'),
      parkingType: _optionalString(value, 'parking_type'),
      lengthM: _optionalDouble(value, 'length_m'),
      widthM: _optionalDouble(value, 'width_m'),
      hourlyRatePaise: _optionalInt(value, 'hourly_rate_paise'),
      reviewNote: _optionalString(value, 'review_note'),
      vehicleTypes: List.unmodifiable(vehicleTypes),
      hours: List.unmodifiable(hoursValue.map(ListingOperatingHours.fromJson)),
      photos: List.unmodifiable(photos),
      documents: List.unmodifiable(documents),
    );
  }

  static String? _optionalString(Map<String, dynamic> value, String key) {
    final field = value[key];
    if (field == null) {
      return null;
    }
    if (field is String) {
      return field;
    }
    throw FormatException('$key must be text or null.');
  }

  static double? _optionalDouble(Map<String, dynamic> value, String key) {
    final field = value[key];
    if (field == null || field is num) {
      return field?.toDouble();
    }
    throw FormatException('$key must be numeric or null.');
  }

  static int? _optionalInt(Map<String, dynamic> value, String key) {
    final field = value[key];
    if (field == null) {
      return null;
    }
    if (field is int) {
      return field;
    }
    throw FormatException('$key must be an integer or null.');
  }
}

class ListingDraftInput {
  const ListingDraftInput({
    required this.vehicleTypes,
    required this.hours,
    this.title,
    this.description,
    this.addressPrivate,
    this.locality,
    this.latitude,
    this.longitude,
    this.accessInstructions,
    this.parkingType,
    this.lengthM,
    this.widthM,
    this.hourlyRatePaise,
    this.minimumMinutes = 60,
    this.timeZone = 'Asia/Kolkata',
  });

  final String? title;
  final String? description;
  final String? addressPrivate;
  final String? locality;
  final double? latitude;
  final double? longitude;
  final String? accessInstructions;
  final String? parkingType;
  final double? lengthM;
  final double? widthM;
  final List<String> vehicleTypes;
  final int? hourlyRatePaise;
  final int minimumMinutes;
  final String timeZone;
  final List<ListingOperatingHours> hours;

  Map<String, Object?> toJson() => {
    'title': title,
    'description': description,
    'address_private': addressPrivate,
    'locality': locality,
    'latitude': latitude,
    'longitude': longitude,
    'access_instructions': accessInstructions,
    'parking_type': parkingType,
    'length_m': lengthM,
    'width_m': widthM,
    'vehicle_types': vehicleTypes,
    'hourly_rate_paise': hourlyRatePaise,
    'minimum_minutes': minimumMinutes,
    'time_zone': timeZone,
    'hours': hours.map((entry) => entry.toJson()).toList(),
  };
}
