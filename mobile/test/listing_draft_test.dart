import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:sthavya_mobile/features/listings/presentation/owner_listings_section.dart';

void main() {
  testWidgets('owner can reopen and update a saved draft', (tester) async {
    final repository = _FakeListingDraftRepository(
      drafts: [_draft(id: 'listing-1', title: 'DEMO Bay')],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('listing-listing-1')));
    await tester.pumpAndSettle();
    expect(repository.getCalls, 1);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('listing-title')))
          .controller
          ?.text,
      'DEMO Bay',
    );

    await tester.enterText(
      find.byKey(const Key('listing-title')),
      'DEMO Updated Bay',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('save-listing-draft')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();

    expect(repository.saveCalls, 1);
    expect(repository.lastSavedId, 'listing-1');
    expect(repository.lastInput?.title, 'DEMO Updated Bay');
    expect(find.text('DEMO Updated Bay'), findsOneWidget);
  });

  testWidgets('owner can save an incomplete draft', (tester) async {
    final repository = _FakeListingDraftRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-listing')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('save-listing-draft')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();

    expect(repository.saveCalls, 1);
    expect(repository.lastSavedId, isNull);
    expect(repository.lastInput?.title, isNull);
    expect(find.text('Untitled draft'), findsOneWidget);
  });

  testWidgets('rupee input is saved as integer paise', (tester) async {
    final repository = _FakeListingDraftRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-listing')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('listing-rate')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.enterText(find.byKey(const Key('listing-rate')), '30.50');
    await tester.scrollUntilVisible(
      find.byKey(const Key('save-listing-draft')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();

    expect(repository.lastInput?.hourlyRatePaise, 3050);
  });

  testWidgets('invalid dimensions do not reach the repository', (tester) async {
    final repository = _FakeListingDraftRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-listing')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('listing-length')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.enterText(find.byKey(const Key('listing-length')), '0');
    await tester.scrollUntilVisible(
      find.byKey(const Key('save-listing-draft')),
      300,
      scrollable: _formScrollable(),
    );
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();

    expect(
      find.text('Use a value greater than 0 and at most 999.99'),
      findsOneWidget,
    );
    expect(repository.saveCalls, 0);
  });
}

Widget _app(ListingDraftRepository repository) => MaterialApp(
  home: Scaffold(
    body: OwnerListingsSection(
      fullName: 'DEMO Owner',
      repository: repository,
      onSwitchToDriver: () {},
    ),
  ),
);

Finder _formScrollable() => find
    .descendant(
      of: find.byType(Scaffold).last,
      matching: find.byType(Scrollable),
    )
    .first;

ListingDraft _draft({
  required String id,
  required String title,
  String status = 'DRAFT',
}) => ListingDraft(
  id: id,
  title: title,
  status: status,
  isDemo: true,
  minimumMinutes: 60,
  timeZone: 'Asia/Kolkata',
  vehicleTypes: const ['SEDAN'],
  hours: const [
    ListingOperatingHours(weekday: 1, opensAt: '09:00', closesAt: '20:00'),
  ],
);

class _FakeListingDraftRepository implements ListingDraftRepository {
  _FakeListingDraftRepository({List<ListingDraft>? drafts})
    : drafts = drafts ?? [];

  List<ListingDraft> drafts;
  int getCalls = 0;
  int saveCalls = 0;
  String? lastSavedId;
  ListingDraftInput? lastInput;

  @override
  Future<ListingDraftPage> listOwnerDrafts({
    int limit = 20,
    int offset = 0,
  }) async =>
      ListingDraftPage(drafts: List.unmodifiable(drafts), nextOffset: null);

  @override
  Future<ListingDraft> getOwnerDraft(String id) async {
    getCalls++;
    return drafts.firstWhere((draft) => draft.id == id);
  }

  @override
  Future<ListingDraft> saveDraft({
    String? id,
    required ListingDraftInput input,
  }) async {
    saveCalls++;
    lastSavedId = id;
    lastInput = input;
    final saved = ListingDraft(
      id: id ?? 'listing-new',
      title: input.title,
      description: input.description,
      addressPrivate: input.addressPrivate,
      locality: input.locality,
      latitude: input.latitude,
      longitude: input.longitude,
      accessInstructions: input.accessInstructions,
      parkingType: input.parkingType,
      lengthM: input.lengthM,
      widthM: input.widthM,
      hourlyRatePaise: input.hourlyRatePaise,
      minimumMinutes: input.minimumMinutes,
      timeZone: input.timeZone,
      vehicleTypes: List.unmodifiable(input.vehicleTypes),
      hours: List.unmodifiable(input.hours),
      status: 'DRAFT',
      isDemo: true,
    );
    drafts = [saved, ...drafts.where((draft) => draft.id != saved.id)];
    return saved;
  }
}
