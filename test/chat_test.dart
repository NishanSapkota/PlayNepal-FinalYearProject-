import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playnepal/core/theme/app_theme.dart';
import 'package:playnepal/features/activities/widgets/activity_card.dart';
import 'package:playnepal/features/auth/data/auth_models.dart';
import 'package:playnepal/features/chat/screens/chat_groups_screen.dart';
import 'package:playnepal/features/chat/screens/group_chat_screen.dart';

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

  group('Match Group Chat Widget Tests', () {
    testWidgets('GroupChatScreen renders group title, system message, and chat bubbles',
        (tester) async {
      final sampleGroup = {
        'group_id': 10,
        'activity_id': 101,
        'name': 'Saturday Morning Futsal Derby',
        'sport_type': 'Futsal',
        'activity_date': '2026-12-05',
        'location': 'Dhanyentari Futsal, Chabahil',
      };

      final sampleMembers = [
        {
          'user_id': 1,
          'full_name': 'Nishan Host',
          'role': 'host',
          'phone': '+9779812345678',
        },
        {
          'user_id': 2,
          'full_name': 'Bikram Player',
          'role': 'member',
          'phone': '+9779811111111',
        },
      ];

      final sampleMessages = [
        {
          'message_id': 1,
          'sender_id': 1,
          'sender_name': 'Nishan Host',
          'message': 'Bikram Player joined the match group!',
          'message_type': 'system',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'message_id': 2,
          'sender_id': 1,
          'sender_name': 'Nishan Host',
          'message': 'Hey everyone, bring white jerseys for tomorrow!',
          'message_type': 'text',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'message_id': 3,
          'sender_id': 2,
          'sender_name': 'Bikram Player',
          'message': 'Got it, see you at 5:30 PM!',
          'message_type': 'text',
          'created_at': DateTime.now().toIso8601String(),
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: GroupChatScreen(
            currentUser: playerUser,
            groupId: 10,
            initialGroup: sampleGroup,
            initialMembers: sampleMembers,
            initialMessages: sampleMessages,
          ),
        ),
      );

      expect(find.text('Saturday Morning Futsal Derby'), findsOneWidget);
      expect(find.text('Bikram Player joined the match group!'), findsOneWidget);
      expect(find.text('Hey everyone, bring white jerseys for tomorrow!'), findsOneWidget);
      expect(find.text('Got it, see you at 5:30 PM!'), findsOneWidget);
      expect(find.text('Message your match squad...'), findsOneWidget);
    });

    testWidgets('ChatGroupsScreen renders user match chat groups list',
        (tester) async {
      final groups = [
        {
          'group_id': 10,
          'activity_id': 101,
          'name': 'Chabahil 5v5 Futsal',
          'sport_type': 'Futsal',
          'member_count': 4,
          'my_role': 'host',
          'last_message': 'See you at court 1!',
          'last_sender_name': 'Bikram Player',
          'last_message_type': 'text',
          'last_message_at': DateTime.now().toIso8601String(),
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ChatGroupsScreen(
            currentUser: hostUser,
            initialGroups: groups,
          ),
        ),
      );

      expect(find.text('Match Squad Chats'), findsOneWidget);
      expect(find.text('Chabahil 5v5 Futsal'), findsOneWidget);
      expect(find.text('Bikram Player: See you at court 1!'), findsOneWidget);
      expect(find.text('Futsal • 4 players'), findsOneWidget);
      expect(find.text('Host'), findsOneWidget);
    });

    testWidgets('ActivityCard shows Open Match Group Chat button for accepted player and host',
        (tester) async {
      final acceptedActivity = {
        'activity_id': 101,
        'creator_id': '1',
        'creator_name': 'Nishan Host',
        'title': 'Evening Futsal Match',
        'sport_type': 'Futsal',
        'activity_date': '2026-12-05',
        'activity_time': '17:30:00',
        'location': 'Chabahil Arena',
        'players_needed': 4,
        'accepted_players_count': 1,
        'pending_requests_count': 0,
        'chat_group_id': 10,
        'my_request_status': 'accepted',
        'created_at': DateTime.now().toIso8601String(),
      };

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
      expect(find.text('Open Match Group Chat'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ActivityCard(
              activity: acceptedActivity,
              currentUser: hostUser,
              onRefreshRequested: () {},
            ),
          ),
        ),
      );

      expect(find.text('Your Activity'), findsOneWidget);
      expect(find.text('Open Match Group Chat'), findsOneWidget);
    });
  });
}
