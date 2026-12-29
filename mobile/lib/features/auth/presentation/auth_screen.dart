import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/auth/presentation/auth_view_model.dart';

enum _AuthFlow { signIn, signUp, recoverPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.viewModel, super.key});

  final AuthViewModel viewModel;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  _AuthFlow _flow = _AuthFlow.signIn;
  AccountType _accountType = AccountType.driver;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_flow) {
      _AuthFlow.signIn => 'Welcome back',
      _AuthFlow.signUp => 'Create your account',
      _AuthFlow.recoverPassword => 'Reset your password',
    };
    final subtitle = switch (_flow) {
      _AuthFlow.signIn => 'Sign in to find or manage parking bays.',
      _AuthFlow.signUp => 'Set up a DEMO driver or owner profile in seconds.',
      _AuthFlow.recoverPassword => 'Enter your email and we will send a link.',
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SthavyaSpacing.lg,
              vertical: SthavyaSpacing.xxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      const SthavyaBrandMark(size: 56),
                      const SizedBox(height: SthavyaSpacing.sm),
                      Text(
                        'STHAVYA',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(letterSpacing: -0.3),
                      ),
                      const SizedBox(height: 6),
                      const SthavyaDemoBadge(label: 'DEMO · No payment'),
                    ],
                  ).sthavyaFadeSlide(context),
                  const SizedBox(height: SthavyaSpacing.xxl),
                  SthavyaCard(
                    padding: const EdgeInsets.all(SthavyaSpacing.xl),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: SthavyaSpacing.xl),
                          if (_flow == _AuthFlow.signUp) ...[
                            TextFormField(
                              key: const Key('register-name'),
                              controller: _fullNameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(LucideIcons.user, size: 18),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Enter your name'
                                  : null,
                            ),
                            const SizedBox(height: SthavyaSpacing.lg),
                          ],
                          TextFormField(
                            key: const Key('auth-email'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(LucideIcons.mail, size: 18),
                            ),
                            validator: _validateEmail,
                          ),
                          if (_flow != _AuthFlow.recoverPassword) ...[
                            const SizedBox(height: SthavyaSpacing.lg),
                            TextFormField(
                              key: const Key('auth-password'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(
                                  LucideIcons.lock,
                                  size: 18,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? LucideIcons.eye
                                        : LucideIcons.eyeOff,
                                    size: 18,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Enter your password';
                                }
                                if (_flow == _AuthFlow.signUp &&
                                    value.length < 8) {
                                  return 'Use at least 8 characters';
                                }
                                return null;
                              },
                            ),
                          ],
                          if (_flow == _AuthFlow.signUp) ...[
                            const SizedBox(height: SthavyaSpacing.lg),
                            DropdownButtonFormField<AccountType>(
                              key: const Key('register-account-type'),
                              initialValue: _accountType,
                              decoration: const InputDecoration(
                                labelText: 'Account type',
                                prefixIcon: Icon(
                                  LucideIcons.shieldCheck,
                                  size: 18,
                                ),
                              ),
                              items: AccountType.values
                                  .map(
                                    (type) => DropdownMenuItem(
                                      value: type,
                                      child: Text(type.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _accountType = value);
                                }
                              },
                            ),
                          ],
                          if (widget.viewModel.errorMessage
                              case final msg?) ...[
                            const SizedBox(height: SthavyaSpacing.lg),
                            SthavyaNoticeBanner(
                              key: const Key('auth-error'),
                              message: msg,
                              isError: true,
                            ),
                          ],
                          if (widget.viewModel.noticeMessage
                              case final msg?) ...[
                            const SizedBox(height: SthavyaSpacing.lg),
                            SthavyaNoticeBanner(
                              key: const Key('auth-notice'),
                              message: msg,
                            ),
                          ],
                          const SizedBox(height: SthavyaSpacing.xl),
                          FilledButton(
                            key: const Key('auth-submit'),
                            onPressed: widget.viewModel.isBusy ? null : _submit,
                            child: widget.viewModel.isBusy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(switch (_flow) {
                                    _AuthFlow.signIn => 'Sign in',
                                    _AuthFlow.signUp => 'Create account',
                                    _AuthFlow.recoverPassword =>
                                      'Send reset link',
                                  }),
                          ),
                        ],
                      ),
                    ),
                  ).sthavyaFadeSlide(
                    context,
                    delay: const Duration(milliseconds: 60),
                  ),
                  const SizedBox(height: SthavyaSpacing.md),
                  if (_flow == _AuthFlow.signIn) ...[
                    TextButton(
                      onPressed: () => _changeFlow(_AuthFlow.recoverPassword),
                      child: const Text('Forgot password?'),
                    ),
                    OutlinedButton(
                      onPressed: () => _changeFlow(_AuthFlow.signUp),
                      child: const Text('Create an account'),
                    ),
                  ] else
                    TextButton.icon(
                      onPressed: () => _changeFlow(_AuthFlow.signIn),
                      icon: const Icon(LucideIcons.arrowLeft, size: 16),
                      label: const Text('Back to sign in'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Enter your email';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    widget.viewModel.clearMessages();
    final email = _emailController.text.trim().toLowerCase();
    switch (_flow) {
      case _AuthFlow.signIn:
        await widget.viewModel.signIn(
          email: email,
          password: _passwordController.text,
        );
        return;
      case _AuthFlow.signUp:
        await widget.viewModel.signUp(
          fullName: _fullNameController.text.trim(),
          email: email,
          password: _passwordController.text,
          accountType: _accountType,
        );
        return;
      case _AuthFlow.recoverPassword:
        await widget.viewModel.requestPasswordReset(email);
        return;
    }
  }

  void _changeFlow(_AuthFlow flow) {
    widget.viewModel.clearMessages();
    setState(() {
      _flow = flow;
      _passwordController.clear();
    });
  }
}
