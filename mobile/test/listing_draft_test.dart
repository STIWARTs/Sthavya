import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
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

    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const Key('save-listing-draft-quick')));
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
    await tester.tap(find.byKey(const Key('save-listing-draft-quick')));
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

    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('listing-rate')), '30.50');
    await tester.tap(find.byKey(const Key('save-listing-draft-quick')));
    await tester.pumpAndSettle();

    expect(repository.lastInput?.hourlyRatePaise, 3050);
  });

  testWidgets('invalid dimensions do not reach the repository', (tester) async {
    final repository = _FakeListingDraftRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-listing')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('listing-length')), '0');
    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();

    expect(
      find.text('Use a value greater than 0 and at most 999.99'),
      findsOneWidget,
    );
    expect(repository.saveCalls, 0);
  });

  testWidgets('owner can attach DEMO photo and submit complete listing', (
    tester,
  ) async {
    final repository = _FakeListingDraftRepository(
      drafts: [_completeDraft(id: 'listing-complete')],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('listing-listing-complete')));
    await tester.pumpAndSettle();

    // Advance Location -> Bay details -> Price & hours -> Photos
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('listing-step-next')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('add-demo-photo')));
    await tester.pumpAndSettle();
    expect(repository.photoAdds, 1);

    // Advance to Review & submit
    await tester.tap(find.byKey(const Key('listing-step-next')));
    await tester.pumpAndSettle();

    // Submit button must remain disabled until authority declaration is checked
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-listing')))
          .onPressed,
      isNull,
    );

    await tester.ensureVisible(find.byKey(const Key('authority-declaration')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('authority-declaration')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-listing')));
    await tester.pumpAndSettle();

    expect(repository.submitCalls, 1);
    expect(find.text('Waiting for owner'), findsOneWidget);
  });
}

Widget _app(ListingDraftRepository repository) => MaterialApp(
  theme: SthavyaTheme.light(useSystemFont: true),
  home: Scaffold(
    body: OwnerListingsSection(
      fullName: 'DEMO Owner',
      repository: repository,
      onSwitchToDriver: () {},
    ),
  ),
);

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

ListingDraft _completeDraft({required String id}) => ListingDraft(
  id: id,
  title: 'DEMO Complete Bay',
  description: 'Covered synthetic bay',
  addressPrivate: 'Demo lane, Raipur',
  locality: 'Civil Lines, Raipur',
  latitude: 21.2414,
  longitude: 81.6487,
  accessInstructions: 'Ring the demo bell',
  parkingType: 'COVERED',
  lengthM: 5.0,
  widthM: 2.5,
  hourlyRatePaise: 3000,
  minimumMinutes: 60,
  timeZone: 'Asia/Kolkata',
  vehicleTypes: const ['SEDAN'],
  hours: const [
    ListingOperatingHours(weekday: 1, opensAt: '09:00', closesAt: '20:00'),
  ],
  status: 'DRAFT',
  isDemo: true,
);

class _FakeListingDraftRepository implements ListingDraftRepository {
  _FakeListingDraftRepository({List<ListingDraft>? drafts})
    : drafts = drafts ?? [];

  List<ListingDraft> drafts;
  int getCalls = 0;
  int saveCalls = 0;
  int photoAdds = 0;
  int submitCalls = 0;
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
    final existing = drafts.where((d) => d.id == id).firstOrNull;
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
      photos: existing?.photos ?? const [],
      documents: existing?.documents ?? const [],
      status: 'DRAFT',
      isDemo: true,
    );
    drafts = [saved, ...drafts.where((draft) => draft.id != saved.id)];
    return saved;
  }

  @override
  Future<ListingPhoto> addPhoto({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required int displayOrder,
  }) async {
    photoAdds++;
    final photo = ListingPhoto(
      id: 'photo-$photoAdds',
      listingId: listingId,
      storagePath: '$listingId/photos/$fileName',
      displayOrder: displayOrder,
    );
    final current = drafts.firstWhere((d) => d.id == listingId);
    final updated = ListingDraft(
      id: current.id,
      title: current.title,
      description: current.description,
      addressPrivate: current.addressPrivate,
      locality: current.locality,
      latitude: current.latitude,
      longitude: current.longitude,
      accessInstructions: current.accessInstructions,
      parkingType: current.parkingType,
      lengthM: current.lengthM,
      widthM: current.widthM,
      hourlyRatePaise: current.hourlyRatePaise,
      minimumMinutes: current.minimumMinutes,
      timeZone: current.timeZone,
      vehicleTypes: current.vehicleTypes,
      hours: current.hours,
      photos: [...current.photos, photo],
      documents: current.documents,
      status: current.status,
      isDemo: current.isDemo,
    );
    drafts = [updated, ...drafts.where((d) => d.id != listingId)];
    return photo;
  }

  @override
  Future<void> deletePhoto({
    required String listingId,
    required String photoId,
    required String storagePath,
  }) async {}

  @override
  Future<ListingDocument> addDocument({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String documentType,
  }) async => ListingDocument(
    id: 'doc-1',
    listingId: listingId,
    storagePath: '$listingId/documents/$fileName',
    documentType: documentType,
    reviewStatus: 'PENDING',
  );

  @override
  Future<void> deleteDocument({
    required String listingId,
    required String documentId,
    required String storagePath,
  }) async {}

  @override
  Future<ListingDraft> submitListing({
    required String listingId,
    required bool authorityDeclared,
  }) async {
    submitCalls++;
    final current = drafts.firstWhere((d) => d.id == listingId);
    final updated = ListingDraft(
      id: current.id,
      title: current.title,
      description: current.description,
      addressPrivate: current.addressPrivate,
      locality: current.locality,
      latitude: current.latitude,
      longitude: current.longitude,
      accessInstructions: current.accessInstructions,
      parkingType: current.parkingType,
      lengthM: current.lengthM,
      widthM: current.widthM,
      hourlyRatePaise: current.hourlyRatePaise,
      minimumMinutes: current.minimumMinutes,
      timeZone: current.timeZone,
      vehicleTypes: current.vehicleTypes,
      hours: current.hours,
      photos: current.photos,
      documents: current.documents,
      authorityDeclaredAt: '2026-12-29T14:00:00Z',
      status: 'PENDING',
      isDemo: current.isDemo,
    );
    drafts = [updated, ...drafts.where((d) => d.id != listingId)];
    return updated;
  }
}
