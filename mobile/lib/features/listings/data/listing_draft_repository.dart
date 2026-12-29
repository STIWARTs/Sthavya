import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';

class ListingDraftPage {
  const ListingDraftPage({required this.drafts, required this.nextOffset});

  final List<ListingDraft> drafts;
  final int? nextOffset;
}

abstract interface class ListingDraftRepository {
  Future<ListingDraftPage> listOwnerDrafts({int limit = 20, int offset = 0});

  Future<ListingDraft> getOwnerDraft(String id);

  Future<ListingDraft> saveDraft({
    String? id,
    required ListingDraftInput input,
  });
}

class ListingDraftException implements Exception {
  const ListingDraftException({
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
