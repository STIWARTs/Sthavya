import 'package:material_ui/material_ui.dart';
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
      _AuthFlow.signIn => 'Sign in',
      _AuthFlow.signUp => 'Create your account',
      _AuthFlow.recoverPassword => 'Reset your password',
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'STHAVYA',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(title, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    if (_flow == _AuthFlow.signUp) ...[
                      TextFormField(
                        key: const Key('register-name'),
                        controller: _fullNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      key: const Key('auth-email'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateEmail,
                    ),
                    if (_flow != _AuthFlow.recoverPassword) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('auth-password'),
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Enter your password';
                          }
                          if (_flow == _AuthFlow.signUp && value.length < 8) {
                            return 'Use at least 8 characters';
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_flow == _AuthFlow.signUp) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<AccountType>(
                        key: const Key('register-account-type'),
                        initialValue: _accountType,
                        decoration: const InputDecoration(
                          labelText: 'Account type',
                          border: OutlineInputBorder(),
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
                    if (widget.viewModel.errorMessage case final message?)
                      _StatusText(message: message, isError: true),
                    if (widget.viewModel.noticeMessage case final message?)
                      _StatusText(message: message),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('auth-submit'),
                      onPressed: widget.viewModel.isBusy ? null : _submit,
                      child: widget.viewModel.isBusy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(switch (_flow) {
                              _AuthFlow.signIn => 'Sign in',
                              _AuthFlow.signUp => 'Create account',
                              _AuthFlow.recoverPassword => 'Send reset link',
                            }),
                    ),
                    const SizedBox(height: 8),
                    if (_flow == _AuthFlow.signIn) ...[
                      TextButton(
                        onPressed: () => _changeFlow(_AuthFlow.recoverPassword),
                        child: const Text('Forgot password?'),
                      ),
                      TextButton(
                        onPressed: () => _changeFlow(_AuthFlow.signUp),
                        child: const Text('Create an account'),
                      ),
                    ] else
                      TextButton(
                        onPressed: () => _changeFlow(_AuthFlow.signIn),
                        child: const Text('Back to sign in'),
                      ),
                  ],
                ),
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

class _StatusText extends StatelessWidget {
  const _StatusText({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        message,
        key: Key(isError ? 'auth-error' : 'auth-notice'),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
