import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sthavya_mobile/features/listings/data/supabase_listing_draft_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('listing pagination query parameters are encoded as strings', () async {
    final httpClient = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/functions/v1/api/v1/owner/listings');
      expect(request.url.queryParameters, {'limit': '3', 'offset': '7'});
      return http.Response(
        jsonEncode({'data': [], 'next_offset': null}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final supabaseClient = SupabaseClient(
      'http://localhost:54321',
      'test-anon-key',
      httpClient: httpClient,
    );
    addTearDown(() async {
      await supabaseClient.dispose();
      httpClient.close();
    });

    final page = await SupabaseListingDraftRepository(
      supabaseClient,
    ).listOwnerDrafts(limit: 3, offset: 7);

    expect(page.drafts, isEmpty);
    expect(page.nextOffset, isNull);
  });
}
