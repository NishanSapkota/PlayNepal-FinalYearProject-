import 'package:flutter/material.dart';

import 'app.dart';
import 'features/auth/services/api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  const authService = ApiAuthService();

  runApp(PlayNepalApp(authService: authService));
}
