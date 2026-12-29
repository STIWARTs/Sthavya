import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/about_screen.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_screen.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/presentation/owner_listings_section.dart';
import 'package:sthavya_mobile/features/profile/presentation/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.account,
    required this.viewModel,
    required this.listingDraftRepository,
    this.discoveryRepository,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;
  final ListingDraftRepository listingDraftRepository;
  final DiscoveryRepository? discoveryRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showProfile = false;
  bool _driverMode = false;
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.account.accountType == AccountType.owner;
    final isDriverView = !isOwner || _driverMode;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: SthavyaSpacing.lg,
        title: Row(
          children: [
            const SthavyaBrandMark(size: 30),
            const SizedBox(width: SthavyaSpacing.sm),
            const Text('STHAVYA'),
            const SizedBox(width: SthavyaSpacing.sm),
            if (!_showProfile)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDriverView
                      ? SthavyaColors.neutralSoft
                      : SthavyaColors.primarySoft,
                  borderRadius: BorderRadius.circular(SthavyaRadius.pill),
                ),
                child: Text(
                  isDriverView ? 'Driver' : 'Owner',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isDriverView
                        ? SthavyaColors.textSecondary
                        : SthavyaColors.primary,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              );
            },
            child: const Text('About'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              key: const Key('open-profile'),
              tooltip: 'Profile',
              onPressed: () => setState(() => _showProfile = !_showProfile),
              icon: Icon(
                _showProfile
                    ? LucideIcons.circleX
                    : LucideIcons.circleUserRound,
                color: _showProfile
                    ? SthavyaColors.primary
                    : SthavyaColors.text,
              ),
            ),
          ),
        ],
      ),
      body: _showProfile
          ? ProfileScreen(account: widget.account, viewModel: widget.viewModel)
          : _bodyForTab(context, isOwner: isOwner, isDriverView: isDriverView),
      bottomNavigationBar: _showProfile
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: SthavyaColors.border)),
              ),
              child: NavigationBar(
                selectedIndex: _selectedTab.clamp(0, 2),
                onDestinationSelected: (index) {
                  setState(() {
                    _selectedTab = index;
                    if (isDriverView && index == 2) {
                      _showProfile = true;
                      _selectedTab = 0;
                    }
                  });
                },
                destinations: isDriverView
                    ? const [
                        NavigationDestination(
                          icon: Icon(LucideIcons.search),
                          selectedIcon: Icon(LucideIcons.search),
                          label: 'Search',
                        ),
                        NavigationDestination(
                          icon: Icon(LucideIcons.calendarCheck),
                          selectedIcon: Icon(LucideIcons.calendarCheck),
                          label: 'Bookings',
                        ),
                        NavigationDestination(
                          icon: Icon(LucideIcons.user),
                          selectedIcon: Icon(LucideIcons.user),
                          label: 'Profile',
                        ),
                      ]
                    : const [
                        NavigationDestination(
                          icon: Icon(LucideIcons.layoutDashboard),
                          selectedIcon: Icon(LucideIcons.layoutDashboard),
                          label: 'Dashboard',
                        ),
                        NavigationDestination(
                          icon: Icon(LucideIcons.parkingSquare),
                          selectedIcon: Icon(LucideIcons.parkingSquare),
                          label: 'Listings',
                        ),
                        NavigationDestination(
                          icon: Icon(LucideIcons.calendarClock),
                          selectedIcon: Icon(LucideIcons.calendarClock),
                          label: 'Bookings',
                        ),
                      ],
              ),
            ),
    );
  }

  Widget _bodyForTab(
    BuildContext context, {
    required bool isOwner,
    required bool isDriverView,
  }) {
    if (!isDriverView) {
      if (_selectedTab == 2) {
        if (widget.discoveryRepository case final discoveryRepo?) {
          return DiscoveryScreen(
            fullName: widget.account.fullName,
            repository: discoveryRepo,
            isOwner: isOwner,
            errorBanner: widget.viewModel.errorMessage,
            noticeBanner: widget.viewModel.noticeMessage,
            onSwitchToOwner: isOwner
                ? () => setState(() {
                    _driverMode = false;
                    _selectedTab = 0;
                  })
                : null,
          );
        }

        return ListView(
          padding: const EdgeInsets.all(SthavyaSpacing.lg),
          children: [
            Text(
              'Owner bookings',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Manage upcoming reservations and check-ins.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: SthavyaSpacing.xl),
            const SthavyaEmptyState(
              title: 'No bookings yet',
              description: 'Driver reservations and booking reference check-in arrive in M12.',
            ),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        child: OwnerListingsSection(
          fullName: widget.account.fullName,
          repository: widget.listingDraftRepository,
          onSwitchToDriver: () => setState(() {
            _driverMode = true;
            _selectedTab = 0;
          }),
          compactHeader: _selectedTab == 1,
        ),
      );
    }

    if (_selectedTab == 1) {
      if (widget.discoveryRepository case final discoveryRepo?) {
        return DiscoveryScreen(
          fullName: widget.account.fullName,
          repository: discoveryRepo,
          isOwner: isOwner,
          errorBanner: widget.viewModel.errorMessage,
          noticeBanner: widget.viewModel.noticeMessage,
          onSwitchToOwner: isOwner
              ? () => setState(() {
                  _driverMode = false;
                  _selectedTab = 0;
                })
              : null,
        );
      }

      return ListView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        children: [
          Text(
            'Your bookings',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Upcoming and past demo reservations appear here.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: SthavyaSpacing.xl),
          const SthavyaEmptyState(
            title: 'No bookings yet',
            description:
                'Search and booking confirmation arrive in M09 and M11.',
          ),
        ],
      );
    }

    if (widget.discoveryRepository case final discoveryRepo?) {
      return DiscoveryScreen(
        fullName: widget.account.fullName,
        repository: discoveryRepo,
        isOwner: isOwner,
        errorBanner: widget.viewModel.errorMessage,
        noticeBanner: widget.viewModel.noticeMessage,
        onSwitchToOwner: isOwner
            ? () => setState(() {
                _driverMode = false;
                _selectedTab = 0;
              })
            : null,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(SthavyaSpacing.lg),
      children: [
        if (widget.viewModel.errorMessage case final message?) ...[
          SthavyaNoticeBanner(message: message, isError: true),
          const SizedBox(height: SthavyaSpacing.md),
        ],
        if (widget.viewModel.noticeMessage case final message?) ...[
          SthavyaNoticeBanner(message: message),
          const SizedBox(height: SthavyaSpacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${widget.account.fullName}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Driver dashboard',
                    key: const Key('dashboard-title'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            if (isOwner)
              OutlinedButton.icon(
                key: const Key('switch-account-mode'),
                onPressed: () => setState(() {
                  _driverMode = false;
                  _selectedTab = 0;
                }),
                icon: const Icon(LucideIcons.repeat, size: 16),
                label: const Text('Owner mode'),
              ),
          ],
        ).sthavyaFadeSlide(context),
        const SizedBox(height: SthavyaSpacing.lg),
        SthavyaSearchBar(
          hintText: 'Where do you want to park?',
          readOnly: true,
          onFilterTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Discovery filters arrive in M09.')),
            );
          },
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Destination search and live map arrive in M09.'),
              ),
            );
          },
        ).sthavyaFadeSlide(context, delay: const Duration(milliseconds: 50)),
        const SizedBox(height: SthavyaSpacing.lg),
        const SthavyaEmptyState(
          title: 'Find parking near you',
          description: 'Marketplace tools will be added in later milestones. Raipur DEMO search and map view arrive in M09.',
        ),
      ],
    );
  }
}
