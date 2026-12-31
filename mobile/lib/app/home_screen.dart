import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sthavya_mobile/app/services/app_update_service.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/presentation/driver_bookings_screen.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_screen.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/presentation/owner_listings_section.dart';
import 'package:sthavya_mobile/features/owner/data/owner_operations_repository.dart';
import 'package:sthavya_mobile/features/owner/presentation/owner_bookings_screen.dart';
import 'package:sthavya_mobile/features/profile/presentation/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.account,
    required this.viewModel,
    required this.listingDraftRepository,
    this.discoveryRepository,
    this.bookingRepository,
    this.ownerOperationsRepository,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;
  final ListingDraftRepository listingDraftRepository;
  final DiscoveryRepository? discoveryRepository;
  final BookingRepository? bookingRepository;
  final OwnerOperationsRepository? ownerOperationsRepository;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  final Set<String> _visitedTabs = {};
  bool _didCheckUpdates = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdateOnLaunch();
    });
  }

  Future<void> _checkForUpdateOnLaunch() async {
    if (_didCheckUpdates) return;
    _didCheckUpdates = true;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final result = await AppUpdateService.checkForUpdate();
    if (!mounted || result is! AppUpdateAvailable) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissed = prefs.getString(
        AppUpdateService.dismissedVersionPrefsKey,
      );
      if (dismissed == result.info.latestVersion) return;
    } catch (_) {}
    if (!mounted) return;
    final tappedUpdate = await showAppUpdateDialog(context, result.info);
    if (!tappedUpdate) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          AppUpdateService.dismissedVersionPrefsKey,
          result.info.latestVersion,
        );
      } catch (_) {}
    }
  }

  void _selectTab(int index, {required bool isDriverView}) {
    setState(() {
      _selectedTab = index;
      _visitedTabs.add('${isDriverView ? "driver" : "owner"}:$index');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.account.accountType == AccountType.owner;
    final isDriverView = !isOwner;
    final rolePrefix = isDriverView ? 'driver' : 'owner';
    _visitedTabs.add('$rolePrefix:${_selectedTab.clamp(0, 2)}');

    final navItems = isDriverView
        ? const [
            (icon: LucideIcons.search, label: 'Search'),
            (icon: LucideIcons.calendarCheck, label: 'Bookings'),
            (icon: LucideIcons.user, label: 'Profile'),
          ]
        : const [
            (icon: LucideIcons.warehouse, label: 'Listings'),
            (icon: LucideIcons.inbox, label: 'Requests'),
            (icon: LucideIcons.user, label: 'Profile'),
          ];

    return Scaffold(
      // Keep the full-bleed MapLibre surface height constant when the soft
      // keyboard slides up so Android GPUs don't drop/black out the GL context.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        key: ValueKey(rolePrefix),
        index: _selectedTab.clamp(0, 2),
        children: [
          _visitedTabs.contains('$rolePrefix:0')
              ? _buildPrimaryTab(
                  context,
                  isOwner: isOwner,
                  isDriverView: isDriverView,
                )
              : const SizedBox.shrink(),
          _visitedTabs.contains('$rolePrefix:1')
              ? _buildSecondaryTab(context, isDriverView: isDriverView)
              : const SizedBox.shrink(),
          _visitedTabs.contains('$rolePrefix:2')
              ? _buildProfileTab()
              : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: SthavyaNavBar(
        items: navItems,
        selectedIndex: _selectedTab.clamp(0, 2),
        onSelected: (index) => _selectTab(index, isDriverView: isDriverView),
      ),
    );
  }

  Widget _buildProfileTab() {
    return SafeArea(
      bottom: false,
      child: ProfileScreen(
        account: widget.account,
        viewModel: widget.viewModel,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
    );
  }

  Widget _buildSecondaryTab(
    BuildContext context, {
    required bool isDriverView,
  }) {
    if (!isDriverView) {
      if (widget.ownerOperationsRepository case final ownerOps?) {
        return SafeArea(
          bottom: false,
          child: OwnerBookingsScreen(repository: ownerOps),
        );
      }
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            SthavyaSpace.screenX,
            SthavyaSpace.s6,
            SthavyaSpace.screenX,
            SthavyaSpace.s8,
          ),
          children: [
            Text(
              'Requests',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: SthavyaSpace.s8),
            const SthavyaEmptyState(
              title: 'No requests yet',
              description:
                  'Driver requests for your approved bays appear here.',
            ),
          ],
        ),
      );
    }

    if (widget.bookingRepository case final bookingRepo?) {
      return SafeArea(
        bottom: false,
        child: DriverBookingsScreen(
          repository: bookingRepo,
          onFindParking: () => _selectTab(0, isDriverView: true),
        ),
      );
    }
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          SthavyaSpace.screenX,
          SthavyaSpace.s6,
          SthavyaSpace.screenX,
          SthavyaSpace.s8,
        ),
        children: [
          Text(
            'Bookings',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: SthavyaSpace.s8),
          SthavyaEmptyState(
            title: 'No upcoming bookings',
            description: 'Find a bay for your next trip.',
            actionLabel: 'Find parking',
            onAction: () => _selectTab(0, isDriverView: true),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryTab(
    BuildContext context, {
    required bool isOwner,
    required bool isDriverView,
  }) {
    if (!isDriverView) {
      return SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SthavyaSpace.screenX,
            SthavyaSpace.s6,
            SthavyaSpace.screenX,
            SthavyaSpace.s4,
          ),
          child: OwnerListingsSection(
            fullName: widget.account.fullName,
            repository: widget.listingDraftRepository,
          ),
        ),
      );
    }

    if (widget.discoveryRepository case final discoveryRepo?) {
      return DiscoveryScreen(
        fullName: widget.account.fullName,
        repository: discoveryRepo,
        bookingRepository: widget.bookingRepository,
        isOwner: isOwner,
        errorBanner: widget.viewModel.errorMessage,
        noticeBanner: widget.viewModel.noticeMessage,
      );
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          SthavyaSpace.screenX,
          SthavyaSpace.s6,
          SthavyaSpace.screenX,
          SthavyaSpace.s8,
        ),
        children: [
          Text(
            'Search',
            key: const Key('dashboard-title'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: SthavyaSpace.s6),
          const SthavyaEmptyState(
            title: 'Search unavailable',
            description: 'Discovery is not configured for this build.',
          ),
        ],
      ),
    );
  }
}
