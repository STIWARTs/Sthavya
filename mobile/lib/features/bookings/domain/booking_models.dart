import 'dart:math';

class BookingRecord {
  const BookingRecord({
    required this.id,
    required this.listingId,
    required this.startAt,
    required this.endAt,
    required this.vehicleType,
    required this.status,
    required this.amountPaise,
    required this.paymentStatus,
    required this.bookingCode,
    required this.isDemo,
    this.listingTitle,
    this.locality,
    this.addressPrivate,
    this.accessInstructions,
    this.cancellationReason,
    this.driverName,
    this.driverPhone,
    this.driverEmail,
    this.driverAvatarKey,
  });

  final String id;
  final String listingId;
  final DateTime startAt;
  final DateTime endAt;
  final String vehicleType;
  final String status;
  final int amountPaise;
  final String paymentStatus;
  final String bookingCode;
  final bool isDemo;
  final String? listingTitle;
  final String? locality;
  final String? addressPrivate;
  final String? accessInstructions;
  final String? cancellationReason;
  final String? driverName;
  final String? driverPhone;
  final String? driverEmail;
  final String? driverAvatarKey;

  bool get isUpcoming => status == 'CONFIRMED' || status == 'CHECKED_IN';

  factory BookingRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Booking must be an object.');
    }
    return BookingRecord(
      id: value['id'] as String,
      listingId: value['listing_id'] as String,
      listingTitle: value['listing_title'] as String?,
      locality: value['locality'] as String?,
      startAt: DateTime.parse(value['start_at'] as String),
      endAt: DateTime.parse(value['end_at'] as String),
      vehicleType: value['vehicle_type'] as String,
      status: value['status'] as String,
      amountPaise: (value['amount_paise'] as num).toInt(),
      paymentStatus: (value['payment_status'] as String?) ?? 'NOT_REQUIRED',
      bookingCode: (value['booking_code'] as String?) ?? value['id'] as String,
      isDemo: (value['is_demo'] as bool?) ?? true,
      addressPrivate: value['address_private'] as String?,
      accessInstructions: value['access_instructions'] as String?,
      cancellationReason: value['cancellation_reason'] as String?,
      driverName: value['driver_name'] as String?,
      driverPhone: value['driver_phone'] as String?,
      driverEmail: value['driver_email'] as String?,
      driverAvatarKey: value['driver_avatar_key'] as String?,
    );
  }
}

class CreateBookingRequest {
  const CreateBookingRequest({
    required this.requestId,
    required this.listingId,
    required this.startAt,
    required this.endAt,
    required this.vehicleType,
    required this.expectedAmountPaise,
  });

  final String requestId;
  final String listingId;
  final DateTime startAt;
  final DateTime endAt;
  final String vehicleType;
  final int expectedAmountPaise;

  Map<String, Object> toJson() {
    String formatIst(DateTime dt) {
      final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
      String two(int n) => n.toString().padLeft(2, '0');
      return '${ist.year}-${two(ist.month)}-${two(ist.day)}T${two(ist.hour)}:${two(ist.minute)}:00+05:30';
    }

    return {
      'request_id': requestId,
      'listing_id': listingId,
      'start_at': formatIst(startAt),
      'end_at': formatIst(endAt),
      'vehicle_type': vehicleType,
      'expected_amount_paise': expectedAmountPaise,
    };
  }
}

class BookingException implements Exception {
  const BookingException({
    required this.status,
    required this.code,
    required this.message,
  });

  final int status;
  final String code;
  final String message;

  @override
  String toString() => message;
}

String generateRequestUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
