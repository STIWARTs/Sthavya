import 'package:material_ui/material_ui.dart';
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
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(account.fullName, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(account.email),
        const SizedBox(height: 8),
        Text('Account type: ${account.accountType.label}'),
        if (viewModel.errorMessage case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: viewModel.isBusy ? null : viewModel.signOut,
          child: const Text('Sign out'),
        ),
      ],
    );
  }
}
