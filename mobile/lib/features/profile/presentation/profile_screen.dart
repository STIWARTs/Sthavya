import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/about_screen.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.account,
    required this.viewModel,
    this.isDriverMode = true,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
    this.onSwitchRole,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;
  final bool isDriverMode;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final VoidCallback? onSwitchRole;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final initials = account.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.sunken,
                shape: BoxShape.circle,
              ),
              child: Text(
                initials.isEmpty ? 'U' : initials,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: t.ink,
                ),
              ),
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
            if (onSwitchRole != null)
              _ProfileRow(
                key: const Key('switch-account-mode'),
                icon: LucideIcons.repeat,
                label: isDriverMode ? 'Switch to owner' : 'Switch to driver',
                onTap: onSwitchRole!,
              ),
            if (onThemeModeChanged != null)
              _ThemeToggleRow(
                isDark: Theme.of(context).brightness == Brightness.dark,
                onChanged: (dark) => onThemeModeChanged!(
                  dark ? ThemeMode.dark : ThemeMode.light,
                ),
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
      await viewModel.signOut();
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
                    return SthavyaColors.primary;
                  }
                  return const Color(0xFFCBD5E1);
                }),
                trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return SthavyaColors.primary;
                  }
                  return const Color(0xFF94A3B8);
                }),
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
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool trailing;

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
              if (trailing)
                Icon(LucideIcons.chevronRight, size: 18, color: t.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
