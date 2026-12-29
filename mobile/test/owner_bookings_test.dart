import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:sthavya_mobile/features/owner/data/owner_operations_repository.dart';
import 'package:sthavya_mobile/features/owner/presentation/owner_bookings_screen.dart';

void main() {
  testWidgets('owner checks in with matching code and completes checkout', (
    tester,
  ) async {
    final repo = _FakeOwnerOperationsRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: SthavyaTheme.light(useSystemFont: true),
        home: Scaffold(body: OwnerBookingsScreen(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('check-in-b-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('check-in-code-input')),
      'wrong-code',
    );
    await tester.tap(find.byKey(const Key('confirm-check-in-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Booking reference does not match.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('check-in-code-input')), 'b-1');
    await tester.tap(find.byKey(const Key('confirm-check-in-btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('complete-b-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('complete-b-1')));
    await tester.pumpAndSettle();
    expect(repo.current.status, 'COMPLETED');
  });
}

class _FakeOwnerOperationsRepository implements OwnerOperationsRepository {
  BookingRecord current = BookingRecord(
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
    bookingCode: 'b-1',
    isDemo: true,
  );

  @override
  Future<List<BookingRecord>> listOwnerBookings({String? status}) async => [
    current,
  ];

  @override
  Future<BookingRecord> checkInBooking({
    required String bookingId,
    required String bookingCode,
  }) async {
    if (bookingCode != current.bookingCode) {
      throw const BookingException(
        status: 422,
        code: 'BOOKING_CODE_MISMATCH',
        message: 'Booking reference does not match.',
      );
    }
    current = BookingRecord(
      id: current.id,
      listingId: current.listingId,
      listingTitle: current.listingTitle,
      locality: current.locality,
      startAt: current.startAt,
      endAt: current.endAt,
      vehicleType: current.vehicleType,
      status: 'CHECKED_IN',
      amountPaise: current.amountPaise,
      paymentStatus: current.paymentStatus,
      bookingCode: current.bookingCode,
      isDemo: current.isDemo,
    );
    return current;
  }

  @override
  Future<BookingRecord> completeBooking(String bookingId) async {
    current = BookingRecord(
      id: current.id,
      listingId: current.listingId,
      listingTitle: current.listingTitle,
      locality: current.locality,
      startAt: current.startAt,
      endAt: current.endAt,
      vehicleType: current.vehicleType,
      status: 'COMPLETED',
      amountPaise: current.amountPaise,
      paymentStatus: current.paymentStatus,
      bookingCode: current.bookingCode,
      isDemo: current.isDemo,
    );
    return current;
  }

  @override
  Future<BookingRecord> markNoShow(String bookingId) async => current;
}
