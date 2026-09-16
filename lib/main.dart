import 'package:flutter/material.dart';

import 'app.dart';
import 'features/auth/services/mock_auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO(backend): Swap MockAuthService for a real HTTP AuthService
  // once the PlayNepal API is available.
  final authService = MockAuthService();

  runApp(PlayNepalApp(authService: authService));
}
