import '../data/auth_models.dart';

/// Application-facing authentication contract.
///
/// TODO: Replace [MockAuthService] with an implementation that calls the
/// PlayNepal backend (e.g. POST /auth/login and POST /auth/register).
/// Do not introduce Firebase, Supabase, or another provider unless requested.
abstract class AuthService {
  Future<AuthResult> login({
    required String identifier,
    required String password,
  });

  Future<AuthResult> register(RegisterRequest request);
}
