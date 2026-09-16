import '../data/auth_models.dart';
import 'auth_service.dart';

class _StoredAccount {
  const _StoredAccount({required this.user, required this.password});

  final AuthUser user;
  final String password;
}

/// In-memory mock used for UI testing until the real API exists.
///
/// Passwords live only in RAM for this session. They are never written to
/// disk, SharedPreferences, or logs.
///
/// TODO(backend): Delete this class when wiring a real AuthService that
/// sends credentials over HTTPS and stores tokens securely (e.g. flutter_secure_storage).
class MockAuthService implements AuthService {
  MockAuthService() {
    _accounts.add(
      const _StoredAccount(
        user: AuthUser(
          id: 'demo-user',
          fullName: 'Demo Player',
          email: 'demo@playnepal.com',
          phone: '+9779812345678',
        ),
        password: 'PlayNepal1',
      ),
    );
  }

  final List<_StoredAccount> _accounts = [];

  static const _networkDelay = Duration(milliseconds: 900);

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(_networkDelay);

    // TODO(backend): POST identifier + password to the login endpoint.
    // Never persist the raw password on the device.
    final normalized = identifier.trim().toLowerCase();
    final digits = identifier.replaceAll(RegExp(r'[^\d]'), '');
    _StoredAccount? match;
    for (final account in _accounts) {
      final email = account.user.email.toLowerCase();
      final phone = account.user.phone.replaceAll(RegExp(r'[^\d]'), '');
      final identifierMatches =
          email == normalized ||
          phone == digits ||
          (digits.isNotEmpty && phone.endsWith(digits));
      if (identifierMatches) {
        match = account;
        break;
      }
    }

    if (match == null || match.password != password) {
      return const AuthResult.failure(
        'Incorrect email/phone or password. Please try again.',
      );
    }

    return AuthResult.success(match.user);
  }

  @override
  Future<AuthResult> register(RegisterRequest request) async {
    await Future<void>.delayed(_networkDelay);

    // TODO(backend): POST the registration payload to the API. The server
    // should hash passwords (e.g. bcrypt/argon2). The app must never store them.
    final email = request.email.trim().toLowerCase();
    final phone = request.phone.trim();

    final alreadyUsed = _accounts.any(
      (account) =>
          account.user.email.toLowerCase() == email ||
          account.user.phone == phone,
    );

    if (alreadyUsed) {
      return const AuthResult.failure(
        'An account with this email or phone number already exists.',
      );
    }

    final user = AuthUser(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fullName: request.fullName.trim(),
      email: email,
      phone: phone,
    );

    _accounts.add(_StoredAccount(user: user, password: request.password));
    return AuthResult.success(user);
  }
}
