import 'package:flutter/foundation.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';

class OwnerListingsViewModel extends ChangeNotifier {
  OwnerListingsViewModel(this._repository);

  final ListingDraftRepository _repository;
  List<ListingDraft> drafts = const [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      drafts = (await _repository.listOwnerDrafts()).drafts;
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

class ListingDraftFormViewModel extends ChangeNotifier {
  ListingDraftFormViewModel(this._repository);

  final ListingDraftRepository _repository;
  ListingDraft? draft;
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  Future<void> load(String id) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      draft = await _repository.getOwnerDraft(id);
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save({String? id, required ListingDraftInput input}) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      draft = await _repository.saveDraft(id: id, input: input);
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
