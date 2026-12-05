import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playnepal/core/theme/app_theme.dart';
import 'package:playnepal/features/activities/widgets/activity_card.dart';
import 'package:playnepal/features/auth/data/auth_models.dart';
import 'package:playnepal/features/home/screens/home_screen.dart';

void main() {
  const hostUser = AuthUser(
    id: '1',
    fullName: 'Nishan Host',
    email: 'host@playnepal.com',
    phone: '+9779812345678',
    token: 'jwt-host',
  );

  const playerUser = AuthUser(
    id: '2',
    fullName: 'Bikram Player',
    email: 'player@playnepal.com',
    phone: '+9779811111111',
    token: 'jwt-player',
  );

  final sampleActivity = {
    'activity_id': 101,
    'creator_id': '1',
    'creator_name': 'Nishan Host',
    'title': 'Saturday Morning Futsal Derby',
    'sport_type': 'Futsal',
    'activity_date': '2026-10-15',
    'activity_time': '17:30:00',
    'location': 'Dhanyentari Futsal, Chabahil',
    'players_needed': 4,
    'accepted_players_count': 1,
    'pending_requests_count': 2,
    'description': 'Friendly match, open to all skill levels!',
    'status': 'open',
    'created_at': DateTime.now().toIso8601String(),
    'my_request_status': null,
  };

  group('ActivityCard Facebook-style Feed Tests', () {
    testWidgets('renders activity card for a visiting player with Request to Join button',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ActivityCard(
              activity: sampleActivity,
              currentUser: playerUser,
              onRefreshRequested: () {},
            ),
          ),
        ),
      );

      expect(find.text('Nishan Host'), findsOneWidget);
      expect(find.text('Organizer'), findsOneWidget);
      expect(find.text('Futsal'), findsOneWidget);
      expect(find.text('Saturday Morning Futsal Derby'), findsOneWidget);
      expect(find.text('Dhanyentari Futsal, Chabahil'), findsOneWidget);
      expect(find.text('1/4 Joined'), findsOneWidget);
      expect(find.text('3 Spots Left'), findsOneWidget);
      expect(find.text('Request to Join'), findsOneWidget);
    });

    testWidgets('renders activity card for host with Your Activity and Manage button',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ActivityCard(
              activity: sampleActivity,
              currentUser: hostUser,
              onRefreshRequested: () {},
            ),
          ),
        ),
      );

      expect(find.text('Your Activity'), findsOneWidget);
      expect(find.text('Manage (2 pending)'), findsOneWidget);
    });

    testWidgets('renders activity card with pending status for player', (tester) async {
      final pendingActivity = Map<String, dynamic>.from(sampleActivity);
      pendingActivity['my_request_status'] = 'pending';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ActivityCard(
              activity: pendingActivity,
              currentUser: playerUser,
              onRefreshRequested: () {},
            ),
          ),
        ),
      );

      expect(find.text('Request Pending Approval'), findsOneWidget);
    });

    testWidgets('renders activity card with accepted status for player', (tester) async {
      final acceptedActivity = Map<String, dynamic>.from(sampleActivity);
      acceptedActivity['my_request_status'] = 'accepted';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ActivityCard(
              activity: acceptedActivity,
              currentUser: playerUser,
              onRefreshRequested: () {},
            ),
          ),
        ),
      );

      expect(find.text('Joined / Request Accepted'), findsOneWidget);
    });
  });

  group('HomeScreen Sports Filter Bar Tests', () {
    testWidgets('HomeScreen renders sport filter category chips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const HomeScreen(user: playerUser),
        ),
      );

      expect(find.text('PlayNepal'), findsOneWidget);
      expect(find.text('All Sports'), findsOneWidget);
      expect(find.text('Futsal'), findsOneWidget);
      expect(find.text('Cricket'), findsOneWidget);
      expect(find.text('Basketball'), findsOneWidget);
      expect(find.text('Host Match'), findsOneWidget);
    });
  });
}
