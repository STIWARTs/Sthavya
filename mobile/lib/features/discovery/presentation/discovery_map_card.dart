import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

class DiscoveryMapCard extends StatefulWidget {
  const DiscoveryMapCard({
    required this.centerLat,
    required this.centerLng,
    required this.radiusM,
    required this.onSelectLocation,
    this.results = const [],
    this.selectedListingId,
    this.onSelectListing,
    this.height = 220,
    super.key,
  });

  final double centerLat;
  final double centerLng;
  final int radiusM;
  final ValueChanged<LatLng> onSelectLocation;
  final List<DiscoveryListing> results;
  final String? selectedListingId;
  final ValueChanged<String>? onSelectListing;
  final double height;

  @override
  State<DiscoveryMapCard> createState() => _DiscoveryMapCardState();
}

class _DiscoveryMapCardState extends State<DiscoveryMapCard> {
  final _controller = MapController();

  @override
  void didUpdateWidget(covariant DiscoveryMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.centerLat != widget.centerLat ||
        oldWidget.centerLng != widget.centerLng) {
      _controller.move(
        LatLng(widget.centerLat, widget.centerLng),
        _controller.camera.zoom,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final center = LatLng(widget.centerLat, widget.centerLng);
    final zoom = switch (widget.radiusM) {
      <= 1000 => 14.2,
      <= 3000 => 13.0,
      _ => 12.1,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(SthavyaRadius.card),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: SthavyaColors.surfaceMuted,
          border: Border.all(color: SthavyaColors.border),
          borderRadius: BorderRadius.circular(SthavyaRadius.card),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: center,
                initialZoom: zoom,
                minZoom: 10,
                maxZoom: 18,
                onTap: (_, point) => widget.onSelectLocation(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.sthavya_mobile',
                ),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: center,
                      radius: widget.radiusM.toDouble(),
                      useRadiusInMeter: true,
                      color: SthavyaColors.primary.withValues(alpha: 0.08),
                      borderColor: SthavyaColors.primary.withValues(alpha: 0.4),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    // Selected destination / search center pin
                    Marker(
                      point: center,
                      width: 36,
                      height: 36,
                      alignment: Alignment.topCenter,
                      child: Container(
                        decoration: BoxDecoration(
                          color: SthavyaColors.text,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          LucideIcons.mapPin,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Approximate parking listing pins
                    ...widget.results.map((listing) {
                      final isSelected = listing.id == widget.selectedListingId;
                      final rate = (listing.hourlyRatePaise / 100)
                          .toStringAsFixed(0);
                      return Marker(
                        point: LatLng(listing.approxLat, listing.approxLng),
                        width: 66,
                        height: 34,
                        child: GestureDetector(
                          onTap: () => widget.onSelectListing?.call(listing.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? SthavyaColors.primary
                                  : SthavyaColors.surface,
                              borderRadius: BorderRadius.circular(
                                SthavyaRadius.pill,
                              ),
                              border: Border.all(
                                color: isSelected
                                    ? SthavyaColors.primaryPressed
                                    : SthavyaColors.borderStrong,
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              '₹$rate',
                              style: SthavyaTheme.tabular(
                                TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : SthavyaColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
            // Hint pill top-left
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: SthavyaColors.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(SthavyaRadius.pill),
                  border: Border.all(color: SthavyaColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.mousePointerClick,
                      size: 12,
                      color: SthavyaColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      widget.results.isEmpty
                          ? 'Tap map to set pin'
                          : '${widget.results.length} approx. pin${widget.results.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: SthavyaColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Recenter button top-right
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: SthavyaColors.surface.withValues(alpha: 0.92),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SthavyaRadius.sm),
                  side: const BorderSide(color: SthavyaColors.border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(SthavyaRadius.sm),
                  onTap: () => _controller.move(center, zoom),
                  child: const Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      LucideIcons.locateFixed,
                      size: 16,
                      color: SthavyaColors.text,
                    ),
                  ),
                ),
              ),
            ),
            // OSM attribution bottom-right
            Positioned(
              bottom: 6,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '© OpenStreetMap',
                  style: TextStyle(fontSize: 9, color: SthavyaColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
