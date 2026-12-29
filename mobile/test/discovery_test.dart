import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_screen.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';

void main() {
  testWidgets(
    'driver starts on map with Civil Lines bay and DEMO stamp, opens trip editor to search, toggles list/map, and opens detail quote',
    (tester) async {
      final repo = _FakeDiscoveryRepository(results: const [_sampleListing]);
      await tester.pumpWidget(_app(repo));
      await tester.pumpAndSettle();

      // Starts on the full-screen map view with the DEMO Raipur pin sheet.
      expect(find.byKey(const Key('discovery-map-view')), findsOneWidget);
      expect(find.byKey(const Key('demo-parking-sheet')), findsOneWidget);
      expect(find.text('Civil Lines Bay'), findsOneWidget);
      expect(find.text('DEMO'), findsOneWidget);
      expect(find.text('Photos by owner'), findsNothing);
      expect(find.text('24 reviews'), findsOneWidget);

      // Open Trip editor via trip pill and run search.
      await tester.tap(find.text('Civil Lines, Raipur').first);
      await tester.pumpAndSettle();
      expect(find.text('Plan your parking'), findsOneWidget);
      await tester.tap(find.byKey(const Key('search-parking-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Covered Bay'), findsWidgets);
      expect(find.textContaining('₹60 total'), findsOneWidget);

      // Switch to List view and back to Map view.
      await tester.tap(find.byKey(const Key('view-mode-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('discovery-map-view')), findsNothing);
      expect(find.text('Covered Bay'), findsOneWidget);

      await tester.tap(find.byKey(const Key('view-mode-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('discovery-map-view')), findsOneWidget);

      // Open booking detail quote.
      await tester.ensureVisible(find.text('Request booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Request booking'));
      await tester.pumpAndSettle();
      expect(find.text('Parking details'), findsOneWidget);
      expect(find.byKey(const Key('review-booking-cta')), findsOneWidget);
    },
  );

  testWidgets('empty search shows clear empty state', (tester) async {
    final repo = _FakeDiscoveryRepository(results: const []);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Civil Lines, Raipur').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('search-parking-btn')));
    await tester.pumpAndSettle();
    expect(find.text('No bays free for this time'), findsOneWidget);
  });

  testWidgets('error state shows Try again action', (tester) async {
    final repo = _FakeDiscoveryRepository(shouldFail: true);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Civil Lines, Raipur').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('search-parking-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });
}

Widget _app(DiscoveryRepository repo) => MaterialApp(
  theme: SthavyaTheme.light(useSystemFont: true),
  home: Scaffold(
    body: DiscoveryScreen(fullName: 'Demo Driver', repository: repo),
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

class _FakeDiscoveryRepository implements DiscoveryRepository {
  _FakeDiscoveryRepository({this.results = const [], this.shouldFail = false});

  final List<DiscoveryListing> results;
  final bool shouldFail;

  @override
  Future<List<DiscoveryListing>> searchListings(DiscoveryQuery query) async {
    if (shouldFail) throw StateError('Network unavailable');
    return results;
  }

  @override
  Future<DiscoveryListingDetail> getListingDetail(
    String listingId, {
    DateTime? startAt,
    DateTime? endAt,
  }) async => const DiscoveryListingDetail(
    id: 'bay-1',
    title: 'DEMO Covered Bay',
    description: 'Synthetic shaded bay in Raipur.',
    locality: 'Civil Lines, Raipur',
    approxLat: 21.24,
    approxLng: 81.65,
    parkingType: 'COVERED',
    lengthM: 5.0,
    widthM: 2.5,
    hourlyRatePaise: 3000,
    minimumMinutes: 60,
    timeZone: 'Asia/Kolkata',
    quoteAmountPaise: 6000,
    vehicleTypes: ['SEDAN'],
    hours: [
      ListingOperatingHours(weekday: 1, opensAt: '09:00', closesAt: '20:00'),
    ],
    photos: [],
    isDemo: true,
  );
}
