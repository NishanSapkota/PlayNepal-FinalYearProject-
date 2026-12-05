import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../chat/screens/group_chat_screen.dart';
import 'manage_requests_sheet.dart';

class ActivityCard extends StatefulWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.currentUser,
    required this.onRefreshRequested,
  });

  final Map<String, dynamic> activity;
  final AuthUser? currentUser;
  final VoidCallback onRefreshRequested;

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  bool _isJoining = false;
  late String? _myStatus;
  late int _acceptedPlayers;
  late int _totalPlayers;
  late int _pendingRequests;

  @override
  void initState() {
    super.initState();
    _myStatus = widget.activity['my_request_status']?.toString();
    _acceptedPlayers =
        int.tryParse(widget.activity['accepted_players_count']?.toString() ?? '0') ??
            0;
    _totalPlayers =
        int.tryParse(widget.activity['players_needed']?.toString() ?? '1') ?? 1;
    _pendingRequests =
        int.tryParse(widget.activity['pending_requests_count']?.toString() ?? '0') ??
            0;
  }

  @override
  void didUpdateWidget(covariant ActivityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity != widget.activity) {
      _myStatus = widget.activity['my_request_status']?.toString();
      _acceptedPlayers =
          int.tryParse(widget.activity['accepted_players_count']?.toString() ?? '0') ??
              0;
      _totalPlayers =
          int.tryParse(widget.activity['players_needed']?.toString() ?? '1') ?? 1;
      _pendingRequests =
          int.tryParse(widget.activity['pending_requests_count']?.toString() ?? '0') ??
              0;
    }
  }

  IconData _getSportIcon(String sport) {
    switch (sport.toLowerCase()) {
      case 'cricket':
        return Icons.sports_cricket_outlined;
      case 'basketball':
        return Icons.sports_basketball_outlined;
      case 'football':
        return Icons.sports_soccer_outlined;
      case 'volleyball':
        return Icons.sports_volleyball_outlined;
      case 'trekking/hiking':
        return Icons.hiking_outlined;
      case 'futsal':
      default:
        return Icons.sports_soccer;
    }
  }

  String _formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return 'TBD';
    return rawDate;
  }

  String _formatTime(String? rawTime) {
    if (rawTime == null || rawTime.isEmpty) return '';
    final parts = rawTime.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = parts[1];
      final period = hour >= 12 ? 'PM' : 'AM';
      final formattedHour = hour == 0
          ? 12
          : hour > 12
              ? hour - 12
              : hour;
      return '$formattedHour:$minute $period';
    }
    return rawTime;
  }

  String _formatRelativeTime(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return 'Recently';
    try {
      final date = DateTime.parse(createdAt);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) {
        return diff.inMinutes <= 1 ? 'Just now' : '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h ago';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}d ago';
      }
      return '${date.month}/${date.day}/${date.year}';
    } catch (_) {
      return 'Recently';
    }
  }

  Future<void> _requestToJoin() async {
    final user = widget.currentUser;
    if (user == null || user.token == null || user.token!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please log in to join sports activities.'),
        ),
      );
      return;
    }

    final activityId = widget.activity['activity_id'] as int;

    setState(() => _isJoining = true);

    try {
      final res = await ApiService.joinActivity(
        activityId: activityId,
        token: user.token!,
      );

      if (!mounted) return;

      setState(() {
        _myStatus = res['status']?.toString() ?? 'pending';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.pitch,
          content: Text(
            'Join request sent! The organizer has been notified.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  Future<void> _openManageRequests() async {
    final user = widget.currentUser;
    if (user == null || user.token == null) return;

    final activityId = widget.activity['activity_id'] as int;
    final title = widget.activity['title']?.toString() ?? 'Activity';

    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ManageRequestsSheet(
        activityId: activityId,
        activityTitle: title,
        token: user.token!,
        totalSpots: _totalPlayers,
        acceptedSpots: _acceptedPlayers,
        currentUser: user,
      ),
    );

    if (changed == true && mounted) {
      widget.onRefreshRequested();
    }
  }

  void _openGroupChat() {
    final user = widget.currentUser;
    if (user == null || user.token == null) return;

    final activityId = int.tryParse(widget.activity['activity_id']?.toString() ?? '');
    final groupId = int.tryParse(widget.activity['chat_group_id']?.toString() ?? '');
    final title = widget.activity['title']?.toString() ?? 'Match Group Chat';

    if (activityId == null && groupId == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GroupChatScreen(
          currentUser: user,
          groupId: groupId,
          activityId: activityId,
          initialTitle: title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final title = activity['title']?.toString() ?? 'Untitled Game';
    final sport = activity['sport_type']?.toString() ?? 'Futsal';
    final location = activity['location']?.toString() ?? 'Nepal';
    final date = _formatDate(activity['activity_date']?.toString());
    final time = _formatTime(activity['activity_time']?.toString());
    final description = activity['description']?.toString() ?? '';
    final creatorName = activity['creator_name']?.toString() ?? 'Organizer';
    final createdAt = activity['created_at']?.toString();
    final creatorId = activity['creator_id']?.toString();

    final isCreator = widget.currentUser?.id.isNotEmpty == true &&
        widget.currentUser!.id == creatorId;

    final spotsLeft = (_totalPlayers - _acceptedPlayers).clamp(0, _totalPlayers);
    final isFull = spotsLeft <= 0;

    final initials = creatorName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((p) => p.isNotEmpty ? p[0].toUpperCase() : '')
        .join();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stroke.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Post Header (Facebook-style)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.pitch,
                  child: Text(
                    initials.isNotEmpty ? initials : 'P',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              creatorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          if (isCreator) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.pitch.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'You',
                                style: TextStyle(
                                  color: AppColors.pitch,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Text(
                            'Organizer',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          const Text(
                            ' • ',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          Text(
                            _formatRelativeTime(createdAt),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Sport Badge Pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getSportIcon(sport),
                        size: 15,
                        color: AppColors.pitch,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        sport,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Activity Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
                height: 1.3,
              ),
            ),
          ),

          // Optional Description
          if (description.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.text,
                  height: 1.4,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // 3. Information Grid Box (Date, Time, Venue, Spots)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.stroke.withValues(alpha: 0.6)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 17,
                      color: AppColors.pitch,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        time.isNotEmpty ? '$date • $time' : date,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: AppColors.pitch,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.group_outlined,
                      size: 17,
                      color: AppColors.pitch,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$_acceptedPlayers/$_totalPlayers Joined',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isFull
                            ? AppColors.error.withValues(alpha: 0.12)
                            : AppColors.pitch.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isFull ? 'Full' : '$spotsLeft Spots Left',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isFull ? AppColors.error : AppColors.pitch,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.stroke),

          // 4. Social Action Footer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: isCreator
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: AppColors.pitch,
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Your Activity',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.pitch,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              backgroundColor: _pendingRequests > 0
                                  ? Colors.amber.shade800
                                  : AppColors.pitch,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: _openManageRequests,
                            icon: const Icon(Icons.group, size: 16),
                            label: Text(
                              _pendingRequests > 0
                                  ? 'Manage ($_pendingRequests pending)'
                                  : 'Manage Requests',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      if (_acceptedPlayers > 0 ||
                          activity['chat_group_id'] != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.pitch,
                            side: const BorderSide(color: AppColors.pitch),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _openGroupChat,
                          icon: const Icon(Icons.chat_bubble_outline, size: 16),
                          label: const Text(
                            'Open Match Group Chat',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _buildPlayerActionButton(isFull),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerActionButton(bool isFull) {
    if (_myStatus == 'accepted') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.pitch.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: AppColors.pitch, size: 18),
                SizedBox(width: 8),
                Text(
                  'Joined / Request Accepted',
                  style: TextStyle(
                    color: AppColors.pitch,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.pitch,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _openGroupChat,
            icon: const Icon(Icons.chat_bubble_outline, size: 17),
            label: const Text(
              'Open Match Group Chat',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    if (_myStatus == 'pending') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.hourglass_top, color: Colors.amber.shade900, size: 18),
            const SizedBox(width: 8),
            Text(
              'Request Pending Approval',
              style: TextStyle(
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    if (_myStatus == 'rejected') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel_outlined, color: AppColors.error, size: 18),
            SizedBox(width: 8),
            Text(
              'Request Declined',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    // Default: Request to Join
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: isFull ? AppColors.muted : AppColors.pitch,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: isFull || _isJoining ? null : _requestToJoin,
      icon: _isJoining
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.person_add_outlined, size: 18),
      label: Text(
        isFull ? 'Activity is Full' : 'Request to Join',
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
