import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:sthavya_mobile/features/bookings/presentation/booking_review_screen.dart';
import 'package:sthavya_mobile/features/bookings/presentation/driver_bookings_screen.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

void main() {
  testWidgets('confirm booking shows success, QR, and no-payment note', (
    tester,
  ) async {
    final repo = _FakeBookingRepository();
    await tester.pumpWidget(_reviewApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('Demo booking — no payment collected.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-booking-btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('booking-qr')), findsOneWidget);
    expect(find.text('Booking confirmed'), findsWidgets);
  });

  testWidgets('conflict shows See other parking and retry reuses request_id', (
    tester,
  ) async {
    final repo = _FakeBookingRepository(failOnceCode: 'SLOT_UNAVAILABLE');
    await tester.pumpWidget(_reviewApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('confirm-booking-btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('see-other-parking-btn')), findsOneWidget);
    final firstId = repo.requestIds.first;

    await tester.tap(find.byKey(const Key('confirm-booking-btn')));
    await tester.pumpAndSettle();
    expect(repo.requestIds.length, 2);
    expect(repo.requestIds.last, firstId);
    expect(find.byKey(const Key('booking-qr')), findsOneWidget);
  });

  testWidgets('driver can cancel confirmed booking from history', (
    tester,
  ) async {
    final repo = _FakeBookingRepository(bookings: [_confirmedBooking]);
    await tester.pumpWidget(
      MaterialApp(
        theme: SthavyaTheme.light(useSystemFont: true),
        home: Scaffold(body: DriverBookingsScreen(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cancel-booking-b-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-cancel-btn')));
    await tester.pumpAndSettle();

    expect(repo.cancelledIds, ['b-1']);
    expect(find.text('No upcoming bookings'), findsOneWidget);
  });
}

Widget _reviewApp(BookingRepository repo) => MaterialApp(
  theme: SthavyaTheme.light(useSystemFont: true),
  home: BookingReviewScreen(
    repository: repo,
    listing: _sampleListing,
    query: _sampleQuery,
  ),
);

const _sampleListing = DiscoveryListing(
  id: 'bay-1',
  title: 'DEMO Covered Bay',
  locality: 'Civil Lines, Raipur',
  approxLat: 21.24,
  approxLng: 81.65,
  distanceM: 500,
  parkingType: 'COVERED',
  lengthM: 5.0,
  widthM: 2.5,
  vehicleTypes: ['SEDAN'],
  hourlyRatePaise: 3000,
  quoteAmountPaise: 6000,
  photos: [],
  isDemo: true,
);

final _sampleQuery = DiscoveryQuery(
  destinationLabel: 'Civil Lines, Raipur',
  latitude: 21.2414,
  longitude: 81.6487,
  startAt: DateTime.utc(2027, 1, 4, 4, 30),
  endAt: DateTime.utc(2027, 1, 4, 6, 30),
);

final _confirmedBooking = BookingRecord(
  id: 'b-1',
  listingId: 'bay-1',
  listingTitle: 'DEMO Covered Bay',
  locality: 'Civil Lines, Raipur',
  startAt: DateTime.utc(2027, 1, 4, 4, 30),
  endAt: DateTime.utc(2027, 1, 4, 6, 30),
  vehicleType: 'SEDAN',
  status: 'CONFIRMED',
  amountPaise: 6000,
  paymentStatus: 'NOT_REQUIRED',
  bookingCode: 'bbff20e3-410c-4d93-9b42-43e16fa10b41',
  isDemo: true,
);

class _FakeBookingRepository implements BookingRepository {
  _FakeBookingRepository({this.failOnceCode, List<BookingRecord>? bookings})
    : bookings = List.of(bookings ?? const []);

  String? failOnceCode;
  final List<BookingRecord> bookings;
  final List<String> requestIds = [];
  final List<String> cancelledIds = [];

  @override
  Future<BookingRecord> createBooking(CreateBookingRequest request) async {
    requestIds.add(request.requestId);
    if (failOnceCode != null) {
      final code = failOnceCode!;
      failOnceCode = null;
      throw BookingException(
        status: 409,
        code: code,
        message: 'This parking space is no longer available.',
      );
    }
    return _confirmedBooking;
  }

  @override
  Future<List<BookingRecord>> listDriverBookings({String? status}) async =>
      List.unmodifiable(bookings);

  @override
  Future<BookingRecord> getBookingDetail(String bookingId) async =>
      bookings.firstWhere((b) => b.id == bookingId);

  @override
  Future<BookingRecord> cancelBooking(String bookingId, String reason) async {
    cancelledIds.add(bookingId);
    bookings.removeWhere((b) => b.id == bookingId);
    return _confirmedBooking;
  }
}
