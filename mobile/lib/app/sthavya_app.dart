import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/home_screen.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/auth/data/auth_repository.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_screen.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';
import 'package:sthavya_mobile/features/auth/presentation/password_update_screen.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/owner/data/owner_operations_repository.dart';

class SthavyaApp extends StatefulWidget {
  const SthavyaApp({
    required this.authRepository,
    required this.listingDraftRepository,
    this.discoveryRepository,
    this.bookingRepository,
    this.ownerOperationsRepository,
    this.useSystemFont = false,
    super.key,
  });

  final AuthRepository authRepository;
  final ListingDraftRepository listingDraftRepository;
  final DiscoveryRepository? discoveryRepository;
  final BookingRepository? bookingRepository;
  final OwnerOperationsRepository? ownerOperationsRepository;
  final bool useSystemFont;

  @override
  State<SthavyaApp> createState() => _SthavyaAppState();
}

class _SthavyaAppState extends State<SthavyaApp> {
  late final AuthViewModel _viewModel;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel(widget.authRepository)..initialize();
  }

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STHAVYA',
      debugShowCheckedModeBanner: false,
      theme: SthavyaTheme.light(useSystemFont: widget.useSystemFont),
      darkTheme: SthavyaTheme.dark(useSystemFont: widget.useSystemFont),
      themeMode: _themeMode,
      home: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) {
          if (!_viewModel.isInitialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (_viewModel.isPasswordRecovery) {
            return PasswordUpdateScreen(viewModel: _viewModel);
          }
          final account = _viewModel.account;
          if (account != null) {
            return HomeScreen(
              account: account,
              viewModel: _viewModel,
              listingDraftRepository: widget.listingDraftRepository,
              discoveryRepository: widget.discoveryRepository,
              bookingRepository: widget.bookingRepository,
              ownerOperationsRepository: widget.ownerOperationsRepository,
              themeMode: _themeMode,
              onThemeModeChanged: _setThemeMode,
            );
          }
          return AuthScreen(viewModel: _viewModel);
        },
      ),
    );
  }
}
