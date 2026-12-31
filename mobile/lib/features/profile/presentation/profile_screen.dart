import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/about_screen.dart';
import 'package:sthavya_mobile/app/services/app_update_service.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_avatar.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.account,
    required this.viewModel,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _currentVersion = '';
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentVersion();
  }

  Future<void> _loadCurrentVersion() async {
    final version = await AppUpdateService.getCurrentVersion();
    if (mounted) {
      setState(() => _currentVersion = version);
    }
  }

  Future<void> _checkForUpdates() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final result = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      switch (result) {
        case AppUpdateAvailable(:final info):
          await showAppUpdateDialog(context, info);
        case AppUpToDate(:final currentVersion):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("You're on the latest version (v$currentVersion)."),
            ),
          );
        case AppUpdateCheckFailed(:final message):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final account = widget.account;
    final viewModel = widget.viewModel;
    final roleLine = account.accountType == AccountType.owner
        ? 'Owner account'
        : 'Driver account';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SthavyaSpace.screenX,
        SthavyaSpace.s6,
        SthavyaSpace.screenX,
        SthavyaSpace.s8,
      ),
      children: [
        Text(
          'Profile',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: SthavyaSpace.s6),
        // Identity block sits directly on canvas (no card).
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SthavyaAvatar(
              key: const Key('profile-avatar'),
              avatarKey: account.avatarKey,
              seed: account.id,
              radius: 28,
            ),
            const SizedBox(width: SthavyaSpace.s4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: SthavyaSpace.s2,
                    runSpacing: SthavyaSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        account.fullName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    account.email,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: t.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    roleLine,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (viewModel.errorMessage case final message?) ...[
          const SizedBox(height: SthavyaSpace.s4),
          SthavyaNoticeBanner(message: message, isError: true),
        ],
        const SizedBox(height: SthavyaSpace.s6),
        ListGroup(
          children: [
            if (widget.onThemeModeChanged != null)
              _ThemeToggleRow(
                isDark: Theme.of(context).brightness == Brightness.dark,
                onChanged: (dark) => widget.onThemeModeChanged!(
                  dark ? ThemeMode.dark : ThemeMode.light,
                ),
              ),
            _ProfileRow(
              key: const Key('profile-check-updates'),
              icon: LucideIcons.download,
              label: 'Check for updates',
              trailingWidget: _checkingUpdate
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_currentVersion.isNotEmpty) ...[
                          Text(
                            'v$_currentVersion',
                            style: SthavyaTheme.tabular(
                              Theme.of(context).textTheme.bodySmall ??
                                  const TextStyle(),
                            ).copyWith(color: t.inkMuted),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: t.inkMuted,
                        ),
                      ],
                    ),
              onTap: _checkForUpdates,
            ),
            _ProfileRow(
              icon: LucideIcons.info,
              label: 'About STHAVYA',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                );
              },
            ),
            _ProfileRow(
              icon: LucideIcons.logOut,
              label: 'Sign out',
              destructive: true,
              trailing: false,
              onTap: viewModel.isBusy ? () {} : () => _confirmSignOut(context),
            ),
          ],
        ),
        const SizedBox(height: SthavyaSpace.s6),
        Text(
          'Demo account. No payment cards or ID documents are stored.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final t = SthavyaTokens.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in with your email anytime.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: t.stop,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.viewModel.signOut();
    }
  }
}

class _ThemeToggleRow extends StatelessWidget {
  const _ThemeToggleRow({
    required this.isDark,
    required this.onChanged,
  });

  final bool isDark;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return InkWell(
      onTap: () => onChanged(!isDark),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SthavyaSpace.s4),
          child: Row(
            children: [
              Icon(
                isDark ? LucideIcons.moon : LucideIcons.sun,
                size: 22,
                color: t.inkMuted,
              ),
              const SizedBox(width: SthavyaSpace.s3),
              Expanded(
                child: Text(
                  'Dark mode',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              Switch(
                key: const Key('profile-theme-switch'),
                value: isDark,
                onChanged: onChanged,
                thumbColor: WidgetStateProperty.all(Colors.white),
                trackColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return const Color(0xFF3B82F6);
                  }
                  return const Color(0xFFCBD5E1);
                }),
                trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return const Color(0xFF60A5FA);
                  }
                  return const Color(0xFF94A3B8);
                }),
                trackOutlineWidth: WidgetStateProperty.all(1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.trailing = true,
    this.trailingWidget,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool trailing;
  final Widget? trailingWidget;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final color = destructive ? t.stop : t.ink;
    final iconColor = destructive ? t.stop : t.inkMuted;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SthavyaSpace.s4),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(width: SthavyaSpace.s3),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: color,
                  ),
                ),
              ),
              if (trailingWidget case final custom?)
                custom
              else if (trailing)
                Icon(LucideIcons.chevronRight, size: 18, color: t.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
