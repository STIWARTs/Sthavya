enum AccountType { driver, owner }

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.driver => 'Driver',
    AccountType.owner => 'Owner',
  };
}

class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.fullName,
    required this.accountType,
  });

  final String id;
  final String email;
  final String fullName;
  final AccountType accountType;
}

class AuthSessionUpdate {
  const AuthSessionUpdate({
    required this.account,
    this.isPasswordRecovery = false,
  });

  final AuthAccount? account;
  final bool isPasswordRecovery;
}

class UnsupportedMobileAccountException implements Exception {
  const UnsupportedMobileAccountException();
}
