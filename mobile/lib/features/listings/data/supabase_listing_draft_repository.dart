import 'dart:convert';
import 'dart:typed_data';

import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseListingDraftRepository implements ListingDraftRepository {
  const SupabaseListingDraftRepository(this._client);

  final SupabaseClient _client;
  static const _function = 'api/v1/owner/listings';
  static const _mediaBucket = 'listing-media';

  @override
  Future<ListingDraftPage> listOwnerDrafts({
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _invoke(
      _function,
      method: HttpMethod.get,
      queryParameters: {'limit': limit.toString(), 'offset': offset.toString()},
    );
    final data = _dataFrom(response.data);
    if (data is! List) {
      throw const FormatException('Listing list response must be an array.');
    }

    final drafts = data.map(ListingDraft.fromJson).toList(growable: false);
    final envelope = response.data;
    if (envelope is! Map<String, dynamic>) {
      throw const FormatException('Listing list response must be an object.');
    }
    final nextOffset = envelope['next_offset'];
    if (nextOffset != null && nextOffset is! int) {
      throw const FormatException('Listing pagination response is invalid.');
    }
    return ListingDraftPage(drafts: drafts, nextOffset: nextOffset as int?);
  }

  @override
  Future<ListingDraft> getOwnerDraft(String id) async {
    final response = await _invoke(
      '$_function/${Uri.encodeComponent(id)}',
      method: HttpMethod.get,
    );
    return ListingDraft.fromJson(_dataFrom(response.data));
  }

  @override
  Future<ListingDraft> saveDraft({
    String? id,
    required ListingDraftInput input,
  }) async {
    final response = await _invoke(
      id == null ? _function : '$_function/${Uri.encodeComponent(id)}',
      method: id == null ? HttpMethod.post : HttpMethod.patch,
      body: input.toJson(),
    );
    return ListingDraft.fromJson(_dataFrom(response.data));
  }

  @override
  Future<ListingPhoto> addPhoto({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required int displayOrder,
  }) async {
    final safeName = _sanitizeFileName(fileName);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final path = '$listingId/photos/$stamp-$safeName';
    await _client.storage
        .from(_mediaBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    final response = await _invoke(
      '$_function/${Uri.encodeComponent(listingId)}/photos',
      method: HttpMethod.post,
      body: {'storage_path': path, 'display_order': displayOrder},
    );
    return ListingPhoto.fromJson(_dataFrom(response.data));
  }

  @override
  Future<void> deletePhoto({
    required String listingId,
    required String photoId,
    required String storagePath,
  }) async {
    await _invoke(
      '$_function/${Uri.encodeComponent(listingId)}/photos/${Uri.encodeComponent(photoId)}',
      method: HttpMethod.delete,
    );
    try {
      await _client.storage.from(_mediaBucket).remove([storagePath]);
    } catch (_) {
      // Metadata deletion succeeded; ignore transient object cleanup errors.
    }
  }

  @override
  Future<ListingDocument> addDocument({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String documentType,
  }) async {
    final safeName = _sanitizeFileName(fileName);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final path = '$listingId/documents/$stamp-$safeName';
    await _client.storage
        .from(_mediaBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    final response = await _invoke(
      '$_function/${Uri.encodeComponent(listingId)}/documents',
      method: HttpMethod.post,
      body: {'storage_path': path, 'document_type': documentType},
    );
    return ListingDocument.fromJson(_dataFrom(response.data));
  }

  @override
  Future<void> deleteDocument({
    required String listingId,
    required String documentId,
    required String storagePath,
  }) async {
    await _invoke(
      '$_function/${Uri.encodeComponent(listingId)}/documents/${Uri.encodeComponent(documentId)}',
      method: HttpMethod.delete,
    );
    try {
      await _client.storage.from(_mediaBucket).remove([storagePath]);
    } catch (_) {
      // Metadata deletion succeeded; ignore transient object cleanup errors.
    }
  }

  @override
  Future<ListingDraft> submitListing({
    required String listingId,
    required bool authorityDeclared,
  }) async {
    final response = await _invoke(
      '$_function/${Uri.encodeComponent(listingId)}/submit',
      method: HttpMethod.post,
      body: {'authority_declared': authorityDeclared},
    );
    return ListingDraft.fromJson(_dataFrom(response.data));
  }

  String _sanitizeFileName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? 'upload.bin' : cleaned;
  }

  Future<FunctionResponse> _invoke(
    String route, {
    required HttpMethod method,
    Object? body,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _client.functions.invoke(
        route,
        method: method,
        body: body,
        queryParameters: queryParameters,
      );
    } on FunctionException catch (error) {
      throw _listingDraftException(error);
    }
  }

  Object? _dataFrom(Object? response) {
    if (response is! Map<String, dynamic> || !response.containsKey('data')) {
      throw const FormatException('Listing API response is missing data.');
    }
    return response['data'];
  }

  ListingDraftException _listingDraftException(FunctionException error) {
    final details = _decodeDetails(error.details);
    final errorObject = details is Map<String, dynamic>
        ? details['error']
        : null;
    if (errorObject is Map<String, dynamic>) {
      final code = errorObject['code'];
      final message = errorObject['message'];
      if (code is String && message is String) {
        return ListingDraftException(
          status: error.status,
          code: code,
          message: message,
        );
      }
    }

    return ListingDraftException(
      status: error.status,
      code: 'REQUEST_FAILED',
      message:
          error.reasonPhrase ??
          'The listing request failed (HTTP ${error.status}).',
    );
  }

  Object? _decodeDetails(Object? details) {
    if (details is String) {
      try {
        return jsonDecode(details);
      } on FormatException {
        return details;
      }
    }
    return details;
  }
}
