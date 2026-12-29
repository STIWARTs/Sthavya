import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';

abstract interface class OwnerOperationsRepository {
  Future<List<BookingRecord>> listOwnerBookings({String? status});

  Future<BookingRecord> checkInBooking({
    required String bookingId,
    required String bookingCode,
  });

  Future<BookingRecord> completeBooking(String bookingId);

  Future<BookingRecord> markNoShow(String bookingId);
}
