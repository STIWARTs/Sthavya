import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.account,
    required this.viewModel,
    super.key,
  });

  final AuthAccount account;
  final AuthViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final initials = account.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return ListView(
      padding: const EdgeInsets.all(SthavyaSpacing.lg),
      children: [
        SthavyaCard(
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SthavyaColors.primarySoft,
                  borderRadius: BorderRadius.circular(SthavyaRadius.card),
                  border: Border.all(color: SthavyaColors.primaryBorder),
                ),
                child: Text(
                  initials.isEmpty ? 'U' : initials,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: SthavyaColors.primary),
                ),
              ),
              const SizedBox(width: SthavyaSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.fullName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.email,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: SthavyaSpacing.sm),
                    Wrap(
                      spacing: SthavyaSpacing.sm,
                      runSpacing: SthavyaSpacing.xs,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SthavyaColors.neutralSoft,
                            borderRadius: BorderRadius.circular(
                              SthavyaRadius.pill,
                            ),
                            border: Border.all(
                              color: SthavyaColors.borderStrong,
                            ),
                          ),
                          child: Text(
                            'Account type: ${account.accountType.label}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        const SthavyaDemoBadge(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).sthavyaFadeSlide(context),
        if (viewModel.errorMessage case final message?) ...[
          const SizedBox(height: SthavyaSpacing.lg),
          SthavyaNoticeBanner(message: message, isError: true),
        ],
        const SizedBox(height: SthavyaSpacing.lg),
        const SthavyaNoticeBanner(
          message: 'Demo profile only. No payment cards or identity documents are stored.',
        ),
        const SizedBox(height: SthavyaSpacing.xl),
        OutlinedButton.icon(
          onPressed: viewModel.isBusy ? null : viewModel.signOut,
          icon: const Icon(LucideIcons.logOut, size: 18),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}
