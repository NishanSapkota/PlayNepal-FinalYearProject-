import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playnepal/core/theme/app_theme.dart';
import 'package:playnepal/features/activities/screens/create_activity_screen.dart';
import 'package:playnepal/features/auth/data/auth_models.dart';
import 'package:playnepal/features/profile/screens/edit_profile_screen.dart';
import 'package:playnepal/features/profile/screens/profile_screen.dart';

void main() {
  const testUser = AuthUser(
    id: '1',
    fullName: 'Nishan Sapkota',
    email: 'nishan@playnepal.com',
    phone: '+9779812345678',
    token: 'dummy-jwt-token',
  );

  group('Profile Feature Tests', () {
    testWidgets('ProfileScreen renders user details and buttons', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ProfileScreen(user: testUser),
        ),
      );

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Nishan Sapkota'), findsWidgets);
      expect(find.text('nishan@playnepal.com'), findsOneWidget);
      expect(find.text('+9779812345678'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('EditProfileScreen pre-populates fields and renders Save Changes',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const EditProfileScreen(user: testUser),
        ),
      );

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Nishan Sapkota'), findsOneWidget);
      expect(find.text('nishan@playnepal.com'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
    });
  });

  group('Create Activity Feature Tests', () {
    testWidgets('CreateActivityScreen renders all 8 form inputs and button',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const CreateActivityScreen(user: testUser),
        ),
      );

      expect(find.text('Create Sports Activity'), findsOneWidget);
      expect(find.text('Sport Type'), findsOneWidget);
      expect(find.text('Futsal'), findsOneWidget);
      expect(find.text('Activity Title'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Location / Venue'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.text('Number of Players Needed'), findsOneWidget);
      expect(find.text('Description (Optional)'), findsOneWidget);
      expect(find.text('Create Activity'), findsOneWidget);
    });
  });
}
