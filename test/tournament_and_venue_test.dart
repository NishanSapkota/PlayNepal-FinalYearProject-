import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:playnepal/features/auth/data/auth_models.dart';
import 'package:playnepal/features/tournaments/screens/tournament_discovery_screen.dart';
import 'package:playnepal/features/venues/screens/venue_discovery_screen.dart';

void main() {
  const dummyUser = AuthUser(
    id: '1',
    fullName: 'Ramesh Sharma',
    email: 'player@example.com',
    phone: '+9779812345678',
    token: 'dummy_token',
  );

  group('Tournament and Venue Discovery Widget Tests', () {
    testWidgets('TournamentDiscoveryScreen renders header and filter chips', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TournamentDiscoveryScreen(currentUser: dummyUser),
          ),
        ),
      );

      // Verify header text
      expect(find.text('Tournament Discovery'), findsOneWidget);
      expect(
        find.text('Compete in official tournaments across Nepal'),
        findsOneWidget,
      );

      // Verify category chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Futsal'), findsOneWidget);
      expect(find.text('Football'), findsOneWidget);
      expect(find.text('Cricket'), findsOneWidget);
      expect(find.text('Basketball'), findsOneWidget);
    });

    testWidgets('VenueDiscoveryScreen renders header, search, and sports chips', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VenueDiscoveryScreen(currentUser: dummyUser),
          ),
        ),
      );

      // Verify header text
      expect(find.text('Venues & Courts'), findsOneWidget);
      expect(
        find.text('Discover sports facilities & book hourly slots'),
        findsOneWidget,
      );

      // Verify search input
      expect(
        find.byType(TextField),
        findsOneWidget,
      );

      // Verify sports chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Futsal'), findsOneWidget);
      expect(find.text('Badminton'), findsOneWidget);
    });
  });
}
