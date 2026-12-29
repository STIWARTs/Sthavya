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
  bool isMutatingMedia = false;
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

  Future<bool> uploadPhoto({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    final current = draft;
    if (current == null) return false;
    final usedOrders = current.photos.map((p) => p.displayOrder).toSet();
    int? nextOrder;
    for (var i = 1; i <= 5; i++) {
      if (!usedOrders.contains(i)) {
        nextOrder = i;
        break;
      }
    }
    if (nextOrder == null) {
      errorMessage = 'A listing can have at most five photos.';
      notifyListeners();
      return false;
    }
    isMutatingMedia = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.addPhoto(
        listingId: listingId,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
        displayOrder: nextOrder,
      );
      draft = await _repository.getOwnerDraft(listingId);
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isMutatingMedia = false;
      notifyListeners();
    }
  }

  Future<bool> removePhoto({
    required String listingId,
    required ListingPhoto photo,
  }) async {
    isMutatingMedia = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.deletePhoto(
        listingId: listingId,
        photoId: photo.id,
        storagePath: photo.storagePath,
      );
      draft = await _repository.getOwnerDraft(listingId);
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isMutatingMedia = false;
      notifyListeners();
    }
  }

  Future<bool> uploadDocument({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String documentType,
  }) async {
    isMutatingMedia = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.addDocument(
        listingId: listingId,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
        documentType: documentType,
      );
      draft = await _repository.getOwnerDraft(listingId);
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isMutatingMedia = false;
      notifyListeners();
    }
  }

  Future<bool> removeDocument({
    required String listingId,
    required ListingDocument document,
  }) async {
    isMutatingMedia = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.deleteDocument(
        listingId: listingId,
        documentId: document.id,
        storagePath: document.storagePath,
      );
      draft = await _repository.getOwnerDraft(listingId);
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isMutatingMedia = false;
      notifyListeners();
    }
  }

  Future<bool> submit({
    required ListingDraftInput input,
    required bool authorityDeclared,
  }) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      final saved = await _repository.saveDraft(id: draft?.id, input: input);
      draft = await _repository.submitListing(
        listingId: saved.id,
        authorityDeclared: authorityDeclared,
      );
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
