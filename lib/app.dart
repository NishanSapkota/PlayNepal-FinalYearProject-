import 'package:flutter/material.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/activities/screens/create_activity_screen.dart';
import 'features/auth/data/auth_models.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/home/screens/home_screen.dart';
import 'features/profile/screens/edit_profile_screen.dart';
import 'features/profile/screens/profile_screen.dart';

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
        final user = settings.arguments is AuthUser
            ? settings.arguments as AuthUser
            : null;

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
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => HomeScreen(user: user),
            );
          case AppRoutes.profile:
            return MaterialPageRoute<dynamic>(
              settings: settings,
              builder: (_) => ProfileScreen(user: user),
            );
          case AppRoutes.editProfile:
            return MaterialPageRoute<dynamic>(
              settings: settings,
              builder: (_) => EditProfileScreen(user: user),
            );
          case AppRoutes.createActivity:
            return MaterialPageRoute<dynamic>(
              settings: settings,
              builder: (_) => CreateActivityScreen(user: user),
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
