import 'dart:convert';

import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseListingDraftRepository implements ListingDraftRepository {
  const SupabaseListingDraftRepository(this._client);

  final SupabaseClient _client;
  static const _function = 'api/v1/owner/listings';

  @override
  Future<ListingDraftPage> listOwnerDrafts({
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _invoke(
      _function,
      method: HttpMethod.get,
      queryParameters: {
        'limit': limit.toString(),
        'offset': offset.toString(),
      },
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
