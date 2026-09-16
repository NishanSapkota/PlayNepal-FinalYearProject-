class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
}

class AuthResult {
  const AuthResult.success(this.user) : errorMessage = null;

  const AuthResult.failure(this.errorMessage) : user = null;

  final AuthUser? user;
  final String? errorMessage;

  bool get isSuccess => user != null;
}

class RegisterRequest {
  const RegisterRequest({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
}
