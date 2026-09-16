import 'package:flutter/material.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_models.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/home/screens/home_screen.dart';

class PlayNepalApp extends StatelessWidget {
  const PlayNepalApp({super.key, required this.authService});

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlayNepal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.login,
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case AppRoutes.login:
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => LoginScreen(authService: authService),
            );
          case AppRoutes.register:
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => RegisterScreen(authService: authService),
            );
          case AppRoutes.home:
            final user = settings.arguments is AuthUser
                ? settings.arguments as AuthUser
                : null;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => HomeScreen(user: user),
            );
          default:
            return MaterialPageRoute<void>(
              builder: (_) => LoginScreen(authService: authService),
            );
        }
      },
    );
  }
}
