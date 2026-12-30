class QuickLoginAccount {
  const QuickLoginAccount({
    required this.label,
    required this.role,
    required this.fullName,
    required this.email,
  });

  final String label;
  final String role;
  final String fullName;
  final String email;
}

class QuickLoginAccounts {
  QuickLoginAccounts._();

  static const QuickLoginAccount customer = QuickLoginAccount(
    label: 'Customer Account',
    role: 'customer',
    fullName: 'Shafin Shadman',
    email: 'shafinshadman2@gmail.com',
  );

  static const QuickLoginAccount provider = QuickLoginAccount(
    label: 'Provider Account',
    role: 'provider',
    fullName: 'shadman',
    email: 'mshadman221412@bscse.uiu.ac.bd',
  );

  static const List<QuickLoginAccount> all = [customer, provider];
}
