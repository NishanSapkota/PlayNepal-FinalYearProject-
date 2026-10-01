class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.token,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String? token;

  AuthUser copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? token,
  }) {
    return AuthUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      token: token ?? this.token,
    );
  }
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
