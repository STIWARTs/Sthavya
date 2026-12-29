import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

abstract interface class DiscoveryRepository {
  Future<List<DiscoveryListing>> searchListings(DiscoveryQuery query);

  Future<DiscoveryListingDetail> getListingDetail(
    String listingId, {
    DateTime? startAt,
    DateTime? endAt,
  });
}
