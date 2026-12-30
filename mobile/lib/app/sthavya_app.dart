import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sthavya_mobile/app/home_screen.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/park_in_intro_screen.dart';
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
    this.showIntro = true,
    super.key,
  });

  final AuthRepository authRepository;
  final ListingDraftRepository listingDraftRepository;
  final DiscoveryRepository? discoveryRepository;
  final BookingRepository? bookingRepository;
  final OwnerOperationsRepository? ownerOperationsRepository;
  final bool useSystemFont;
  final bool showIntro;

  @override
  State<SthavyaApp> createState() => _SthavyaAppState();
}

class _SthavyaAppState extends State<SthavyaApp> {
  static const String _themeModePrefsKey = 'sthavya.theme_mode';

  late final AuthViewModel _viewModel;
  ThemeMode _themeMode = ThemeMode.light;
  late bool _showIntroOverlay = widget.showIntro;
  bool _introExiting = false;

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel(widget.authRepository)..initialize();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_themeModePrefsKey);
      if (!mounted || saved == null) return;
      final restored = switch (saved) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.light,
      };
      if (restored != _themeMode) {
        setState(() => _themeMode = restored);
      }
    } catch (_) {
      // Keep default light theme if preferences are unavailable.
    }
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themeModePrefsKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore storage errors so UI toggle always remains responsive.
    }
  }

  void _dismissIntro(bool disableAnimations) {
    if (!mounted || _introExiting) return;
    if (disableAnimations) {
      setState(() {
        _introExiting = true;
        _showIntroOverlay = false;
      });
      return;
    }
    setState(() => _introExiting = true);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Widget _buildAppHome() {
    if (!_viewModel.isInitialized) {
      return const ColoredBox(color: Colors.white);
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
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STHAVYA',
      debugShowCheckedModeBanner: false,
      theme: SthavyaTheme.light(useSystemFont: widget.useSystemFont),
      darkTheme: SthavyaTheme.dark(useSystemFont: widget.useSystemFont),
      themeMode: _themeMode,
      home: Builder(
        builder: (innerContext) {
          final disableAnimations =
              MediaQuery.disableAnimationsOf(innerContext);
          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, _) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  _buildAppHome(),
                  if (_showIntroOverlay)
                    IgnorePointer(
                      ignoring: _introExiting,
                      child: AnimatedOpacity(
                        opacity: _introExiting ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                        onEnd: () {
                          if (_introExiting && mounted) {
                            setState(() => _showIntroOverlay = false);
                          }
                        },
                        child: ParkInIntroScreen(
                          isDataReady: _viewModel.isInitialized,
                          onComplete: () => _dismissIntro(disableAnimations),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
