import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';

abstract interface class BookingRepository {
  Future<BookingRecord> createBooking(CreateBookingRequest request);

  Future<List<BookingRecord>> listDriverBookings({String? status});

  Future<BookingRecord> getBookingDetail(String bookingId);

  Future<BookingRecord> cancelBooking(String bookingId, String reason);
}
