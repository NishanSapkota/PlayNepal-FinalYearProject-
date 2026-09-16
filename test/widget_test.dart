import 'package:flutter_test/flutter_test.dart';

import 'package:playnepal/app.dart';
import 'package:playnepal/features/auth/services/mock_auth_service.dart';

void main() {
  testWidgets('Login screen renders PlayNepal branding', (tester) async {
    await tester.pumpWidget(PlayNepalApp(authService: MockAuthService()));

    expect(find.text('PlayNepal'), findsWidgets);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}
