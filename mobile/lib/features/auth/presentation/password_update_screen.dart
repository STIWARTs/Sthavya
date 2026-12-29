import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';

class PasswordUpdateScreen extends StatefulWidget {
  const PasswordUpdateScreen({required this.viewModel, super.key});

  final AuthViewModel viewModel;

  @override
  State<PasswordUpdateScreen> createState() => _PasswordUpdateScreenState();
}

class _PasswordUpdateScreenState extends State<PasswordUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a new password')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SthavyaSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SthavyaCard(
              padding: const EdgeInsets.all(SthavyaSpacing.xl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Set a fresh password',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Use at least 8 characters for your account.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: SthavyaSpacing.lg),
                    TextFormField(
                      key: const Key('new-password'),
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New password',
                        prefixIcon: Icon(LucideIcons.lock, size: 18),
                      ),
                      validator: (value) => value == null || value.length < 8
                          ? 'Use at least 8 characters'
                          : null,
                    ),
                    if (widget.viewModel.errorMessage case final message?) ...[
                      const SizedBox(height: SthavyaSpacing.lg),
                      SthavyaNoticeBanner(
                        key: const Key('auth-error'),
                        message: message,
                        isError: true,
                      ),
                    ],
                    const SizedBox(height: SthavyaSpacing.xl),
                    FilledButton(
                      onPressed: widget.viewModel.isBusy ? null : _submit,
                      child: const Text('Update password'),
                    ),
                  ],
                ),
              ),
            ).sthavyaFadeSlide(context),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await widget.viewModel.updatePassword(_passwordController.text);
  }
}
