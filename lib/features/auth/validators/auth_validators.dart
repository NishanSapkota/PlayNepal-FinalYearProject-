abstract final class AuthValidators {
  static final _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  /// Nepal mobile numbers: 10 digits starting with 96, 97, or 98.
  static final _nepalMobilePattern = RegExp(r'^(96|97|98)\d{8}$');

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Please enter your full name.';
    }
    if (name.length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? loginIdentifier(String? value) {
    final identifier = value?.trim() ?? '';
    if (identifier.isEmpty) {
      return 'Enter your email or phone number.';
    }
    if (identifier.contains('@')) {
      return email(identifier);
    }
    return nepalPhone(identifier);
  }

  static String? nepalPhone(String? value) {
    final digits = normalizeNepalPhone(value);
    if (digits.isEmpty) {
      return 'Please enter your phone number.';
    }
    if (!_nepalMobilePattern.hasMatch(digits)) {
      return 'Enter a valid Nepal mobile number (10 digits, starting with 96, 97, or 98).';
    }
    return null;
  }

  /// Returns a 10-digit local number if possible, otherwise the stripped input.
  static String normalizeNepalPhone(String? value) {
    if (value == null) return '';
    var digits = value.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.startsWith('+')) {
      digits = digits.substring(1);
    }
    if (digits.startsWith('977') && digits.length > 3) {
      digits = digits.substring(3);
    }
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  static String toE164Nepal(String? value) {
    return '+977${normalizeNepalPhone(value)}';
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Please enter a password.';
    }
    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
      return 'Password must include at least one letter.';
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Password must include at least one number.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? termsAccepted(bool accepted) {
    if (!accepted) {
      return 'Please accept the terms and conditions to continue.';
    }
    return null;
  }
}
