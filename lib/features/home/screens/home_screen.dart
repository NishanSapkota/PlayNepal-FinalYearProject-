import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.user});

  final AuthUser? user;

  @override
  Widget build(BuildContext context) {
    final displayName = user?.fullName ?? 'Player';

    return Scaffold(
      appBar: AppBar(
        title: const Text('PlayNepal'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () {
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi, $displayName',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This is a temporary home screen for the authentication flow. Games, tournaments, and venue booking will be added later.',
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            _PlaceholderCard(
              icon: Icons.groups_outlined,
              title: 'Find players',
              subtitle: 'Coming soon',
            ),
            const SizedBox(height: 12),
            _PlaceholderCard(
              icon: Icons.sports_soccer_outlined,
              title: 'Join or create games',
              subtitle: 'Coming soon',
            ),
            const SizedBox(height: 12),
            _PlaceholderCard(
              icon: Icons.stadium_outlined,
              title: 'Book venues',
              subtitle: 'Coming soon',
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderCard extends StatelessWidget {
  const _PlaceholderCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.pitch.withValues(alpha: 0.12),
            foregroundColor: AppColors.pitch,
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
