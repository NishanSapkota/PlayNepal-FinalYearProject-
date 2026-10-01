import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.user});

  final AuthUser? user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AuthUser? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
  }

  Future<void> _openProfile() async {
    final updated = await Navigator.of(context).pushNamed(
      AppRoutes.profile,
      arguments: _currentUser,
    );

    if (updated is AuthUser && mounted) {
      setState(() {
        _currentUser = updated;
      });
    }
  }

  void _openCreateActivity() {
    Navigator.of(context).pushNamed(
      AppRoutes.createActivity,
      arguments: _currentUser,
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _currentUser?.fullName.isNotEmpty == true
        ? _currentUser!.fullName
        : 'Player';

    return Scaffold(
      appBar: AppBar(
        title: const Text('PlayNepal'),
        actions: [
          IconButton(
            tooltip: 'My Profile',
            onPressed: _openProfile,
            icon: const Icon(Icons.account_circle_outlined, size: 28),
          ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateActivity,
        backgroundColor: AppColors.pitch,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Create Activity',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
              'Welcome to PlayNepal! Organize or find sports games and match with fellow athletes across Nepal.',
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            _PlaceholderCard(
              icon: Icons.sports_soccer_outlined,
              title: 'Create or join games',
              subtitle: 'Host a match or find players near you',
              badge: 'Active',
              onTap: _openCreateActivity,
            ),
            const SizedBox(height: 12),
            _PlaceholderCard(
              icon: Icons.groups_outlined,
              title: 'Find players',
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
    this.badge,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: onTap != null
                  ? AppColors.pitch.withValues(alpha: 0.4)
                  : AppColors.stroke,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.pitch.withValues(alpha: 0.12),
                foregroundColor: AppColors.pitch,
                child: Icon(icon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.pitch,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppColors.pitch,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
