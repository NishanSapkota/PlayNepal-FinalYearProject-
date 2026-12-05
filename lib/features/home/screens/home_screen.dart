import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../activities/widgets/activity_card.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../chat/screens/chat_groups_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../tournaments/screens/tournament_discovery_screen.dart';
import '../../venues/screens/venue_discovery_screen.dart';
import '../../notifications/widgets/notifications_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.user});

  final AuthUser? user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AuthUser? _currentUser;
  int _currentTabIndex = 0;
  String _selectedSport = 'All';

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _activities = [];
  int _unreadNotifications = 0;

  final List<Map<String, dynamic>> _sportCategories = [
    {'name': 'All', 'label': 'All Sports', 'icon': Icons.sports},
    {'name': 'Futsal', 'label': 'Futsal', 'icon': Icons.sports_soccer},
    {'name': 'Cricket', 'label': 'Cricket', 'icon': Icons.sports_cricket_outlined},
    {'name': 'Basketball', 'label': 'Basketball', 'icon': Icons.sports_basketball_outlined},
    {'name': 'Football', 'label': 'Football', 'icon': Icons.sports_soccer_outlined},
    {'name': 'Volleyball', 'label': 'Volleyball', 'icon': Icons.sports_volleyball_outlined},
    {'name': 'Trekking/Hiking', 'label': 'Trekking', 'icon': Icons.hiking_outlined},
    {'name': 'Other', 'label': 'Other', 'icon': Icons.emoji_events_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _loadActivities();
    _loadUnreadNotifications();
  }

  Future<void> _loadUnreadNotifications() async {
    if (_currentUser?.token == null) return;
    try {
      final count = await ApiService.getUnreadNotificationCount(
        token: _currentUser!.token!,
      );
      if (mounted) {
        setState(() {
          _unreadNotifications = count;
        });
      }
    } catch (_) {}
  }

  void _openNotifications() {
    NotificationsSheet.show(
      context,
      currentUser: _currentUser,
      onNotificationsUpdated: _loadUnreadNotifications,
    );
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await ApiService.getActivities(
        sport: _selectedSport,
        token: _currentUser?.token,
      );
      if (mounted) {
        setState(() {
          _activities = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  void _onSportFilterSelected(String sportName) {
    if (_selectedSport == sportName) return;
    setState(() {
      _selectedSport = sportName;
    });
    _loadActivities();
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

  Future<void> _openCreateActivity() async {
    final created = await Navigator.of(context).pushNamed(
      AppRoutes.createActivity,
      arguments: _currentUser,
    );

    if (created == true && mounted) {
      _loadActivities();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sand,
      appBar: _currentTabIndex == 4
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 0.5,
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.pitch,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _currentTabIndex == 0
                          ? Icons.sports_soccer
                          : _currentTabIndex == 1
                              ? Icons.chat_bubble_outline
                              : _currentTabIndex == 2
                                  ? Icons.emoji_events
                                  : Icons.stadium,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _currentTabIndex == 0
                        ? 'PlayNepal'
                        : _currentTabIndex == 1
                            ? 'Squad Chats'
                            : _currentTabIndex == 2
                                ? 'Tournaments'
                                : 'Venues & Courts',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.pitch,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: _openNotifications,
                  icon: Badge(
                    isLabelVisible: _unreadNotifications > 0,
                    label: Text('$_unreadNotifications'),
                    backgroundColor: const Color(0xFF10B981),
                    child: const Icon(
                      Icons.notifications_outlined,
                      size: 26,
                      color: AppColors.text,
                    ),
                  ),
                ),
                if (_currentTabIndex == 0)
                  IconButton(
                    tooltip: 'My Profile',
                    onPressed: _openProfile,
                    icon: const Icon(
                      Icons.account_circle_outlined,
                      size: 28,
                      color: AppColors.text,
                    ),
                  ),
                IconButton(
                  tooltip: 'Log out',
                  onPressed: () {
                    Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
                  },
                  icon: const Icon(Icons.logout, color: AppColors.muted),
                ),
              ],
            ),
      floatingActionButton: _currentTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openCreateActivity,
              backgroundColor: AppColors.pitch,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text(
                'Host Match',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTabIndex,
        onTap: (index) {
          setState(() {
            _currentTabIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.pitch,
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_soccer),
            label: 'Matches',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Tournaments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.stadium),
            label: 'Venues',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          // Tab 0: Activity Feed
          _buildActivityFeed(),

          // Tab 1: Match Squad Chats
          ChatGroupsScreen(currentUser: _currentUser),

          // Tab 2: Tournaments Discovery
          TournamentDiscoveryScreen(currentUser: _currentUser),

          // Tab 3: Venues & Courts Discovery
          VenueDiscoveryScreen(currentUser: _currentUser),

          // Tab 4: Profile
          ProfileScreen(user: _currentUser),
        ],
      ),
    );
  }

  Widget _buildActivityFeed() {
    final displayName = _currentUser?.fullName.isNotEmpty == true
        ? _currentUser!.fullName
        : 'Player';

    return Column(
      children: [
        // Greeting & Feed Headline Bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $displayName 👋',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Discover or join upcoming sports matches near you',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Horizontal Sports Filter Bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.only(bottom: 12, top: 4),
          child: SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _sportCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _sportCategories[index];
                final name = cat['name'] as String;
                final label = cat['label'] as String;
                final icon = cat['icon'] as IconData;
                final isSelected = _selectedSport == name;

                return InkWell(
                  onTap: () => _onSportFilterSelected(name),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.pitch : AppColors.sand,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.pitch
                            : AppColors.stroke.withValues(alpha: 0.8),
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.pitch.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 16,
                          color: isSelected ? Colors.white : AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        const Divider(height: 1, color: AppColors.stroke),

        // Feed Area
        Expanded(
          child: RefreshIndicator(
            color: AppColors.pitch,
            onRefresh: _loadActivities,
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.pitch),
                  )
                : _errorMessage != null
                    ? ListView(
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.4,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.wifi_off_outlined,
                                      size: 48,
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.pitch,
                                      ),
                                      onPressed: _loadActivities,
                                      child: const Text('Try Again'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : _activities.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.5,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                          radius: 40,
                                          backgroundColor: AppColors.stroke
                                              .withValues(alpha: 0.5),
                                          child: const Icon(
                                            Icons.sports_soccer,
                                            size: 40,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          _selectedSport == 'All'
                                              ? 'No Active Sports Matches'
                                              : 'No $_selectedSport Matches Yet',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _selectedSport == 'All'
                                              ? 'Be the first to organize a sports activity and gather players across Nepal!'
                                              : 'No $_selectedSport matches are scheduled right now. Host one and invite friends!',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: AppColors.pitch,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          onPressed: _openCreateActivity,
                                          icon: const Icon(Icons.add),
                                          label: const Text('Host an Activity'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(
                              top: 8,
                              bottom: 80,
                            ),
                            itemCount: _activities.length,
                            itemBuilder: (context, index) {
                              final activity = _activities[index];
                              return ActivityCard(
                                activity: activity,
                                currentUser: _currentUser,
                                onRefreshRequested: _loadActivities,
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}
