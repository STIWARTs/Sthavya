import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/about_screen.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/presentation/owner_listings_section.dart';
import 'package:sthavya_mobile/features/profile/presentation/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.account,
    required this.viewModel,
    required this.listingDraftRepository,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;
  final ListingDraftRepository listingDraftRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showProfile = false;
  bool _driverMode = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('STHAVYA'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              );
            },
            child: const Text('About'),
          ),
          IconButton(
            key: const Key('open-profile'),
            tooltip: 'Profile',
            onPressed: () => setState(() => _showProfile = !_showProfile),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: _showProfile ? _profileContent() : _dashboardContent(context),
    );
  }

  Widget _profileContent() =>
      ProfileScreen(account: widget.account, viewModel: widget.viewModel);

  Widget _dashboardContent(BuildContext context) {
    final isOwner = widget.account.accountType == AccountType.owner;
    final isDriverView = !isOwner || _driverMode;

    if (isOwner && !isDriverView) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: OwnerListingsSection(
          fullName: widget.account.fullName,
          repository: widget.listingDraftRepository,
          onSwitchToDriver: () => setState(() => _driverMode = true),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.viewModel.errorMessage case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (widget.viewModel.noticeMessage case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(message, textAlign: TextAlign.center),
              ),
            Text(
              'Hello, ${widget.account.fullName}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              isDriverView ? 'Driver dashboard' : 'Owner dashboard',
              key: const Key('dashboard-title'),
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Marketplace tools will be added in later milestones.',
              textAlign: TextAlign.center,
            ),
            if (isOwner) ...[
              const SizedBox(height: 24),
              OutlinedButton(
                key: const Key('switch-account-mode'),
                onPressed: () => setState(() => _driverMode = false),
                child: Text('Switch to owner mode'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
