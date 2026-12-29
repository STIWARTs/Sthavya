import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseDiscoveryRepository implements DiscoveryRepository {
  const SupabaseDiscoveryRepository(this._client);

  final SupabaseClient _client;
  static const _base = 'api/v1/listings';

  @override
  Future<List<DiscoveryListing>> searchListings(DiscoveryQuery query) async {
    final response = await _client.functions.invoke(
      _base,
      method: HttpMethod.get,
      queryParameters: query.toQueryParameters(),
    );
    final payload = response.data;
    if (payload is! Map<String, dynamic> || payload['data'] is! List) {
      throw const FormatException('Search response is missing data.');
    }
    return (payload['data'] as List<dynamic>)
        .map(DiscoveryListing.fromJson)
        .toList(growable: false);
  }

  @override
  Future<DiscoveryListingDetail> getListingDetail(
    String listingId, {
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    String formatIst(DateTime dt) {
      final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
      String two(int n) => n.toString().padLeft(2, '0');
      return '${ist.year}-${two(ist.month)}-${two(ist.day)}T${two(ist.hour)}:${two(ist.minute)}:00+05:30';
    }

    final params = <String, String>{
      if (startAt != null) 'start_at': formatIst(startAt),
      if (endAt != null) 'end_at': formatIst(endAt),
    };
    final response = await _client.functions.invoke(
      '$_base/${Uri.encodeComponent(listingId)}',
      method: HttpMethod.get,
      queryParameters: params.isEmpty ? null : params,
    );
    final payload = response.data;
    if (payload is! Map<String, dynamic> || payload['data'] == null) {
      throw const FormatException('Listing detail response is missing data.');
    }
    return DiscoveryListingDetail.fromJson(payload['data']);
  }
}
