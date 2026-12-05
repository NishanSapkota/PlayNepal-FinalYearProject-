import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import 'group_chat_screen.dart';

class ChatGroupsScreen extends StatefulWidget {
  const ChatGroupsScreen({
    super.key,
    required this.currentUser,
    this.initialGroups,
  });

  final AuthUser? currentUser;
  final List<Map<String, dynamic>>? initialGroups;

  @override
  State<ChatGroupsScreen> createState() => _ChatGroupsScreenState();
}

class _ChatGroupsScreenState extends State<ChatGroupsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _groups = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialGroups != null) {
      _groups = List<Map<String, dynamic>>.from(widget.initialGroups!);
      _isLoading = false;
    } else {
      _loadGroups();
    }
  }

  Future<void> _loadGroups() async {
    final token = widget.currentUser?.token;
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _groups = [];
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await ApiService.getMyChatGroups(token: token);
      if (mounted) {
        setState(() {
          _groups = list;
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

  IconData _getSportIcon(String? sport) {
    switch ((sport ?? '').toLowerCase()) {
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

  String _formatTimeAgo(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m';
      if (diff.inHours < 24) return '${diff.inHours}h';
      if (diff.inDays < 7) return '${diff.inDays}d';
      return '${dt.month}/${dt.day}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sand,
      body: Column(
        children: [
          // Header Card
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Match Squad Chats',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Coordinate timing, venue, and gear with your accepted match squad',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.stroke),

          // List
          Expanded(
            child: RefreshIndicator(
              color: AppColors.pitch,
              onRefresh: _loadGroups,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.pitch),
                    )
                  : _errorMessage != null
                      ? ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.45,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.wifi_off_outlined,
                                        size: 46,
                                        color: AppColors.error,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _errorMessage!,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 14),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.pitch,
                                        ),
                                        onPressed: _loadGroups,
                                        child: const Text('Try Again'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : _groups.isEmpty
                          ? ListView(
                              children: [
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.5,
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(32),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircleAvatar(
                                            radius: 40,
                                            backgroundColor: AppColors.pitch
                                                .withValues(alpha: 0.1),
                                            child: const Icon(
                                              Icons.forum_outlined,
                                              size: 38,
                                              color: AppColors.pitch,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          const Text(
                                            'No Match Group Chats Yet',
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'When a match host accepts a join request, a group chat is automatically created for the squad to discuss further.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 13,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(14),
                              itemCount: _groups.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final group = _groups[index];
                                final groupId = int.tryParse(
                                      group['group_id']?.toString() ?? '',
                                    ) ??
                                    0;
                                final name =
                                    group['name']?.toString() ?? 'Match Squad';
                                final sport =
                                    group['sport_type']?.toString() ?? 'Match';
                                final memberCount =
                                    group['member_count']?.toString() ?? '2';
                                final lastMsg =
                                    group['last_message']?.toString() ??
                                        'Tap to start discussing the match';
                                final lastSender =
                                    group['last_sender_name']?.toString();
                                final lastType =
                                    group['last_message_type']?.toString();
                                final timeStr = _formatTimeAgo(
                                  group['last_message_at']?.toString() ??
                                      group['created_at']?.toString(),
                                );
                                final isHost =
                                    group['my_role']?.toString() == 'host';

                                final preview = (lastType == 'text' &&
                                        lastSender != null &&
                                        lastSender.isNotEmpty)
                                    ? '$lastSender: $lastMsg'
                                    : lastMsg;

                                return InkWell(
                                  onTap: () async {
                                    if (widget.currentUser == null) return;
                                    await Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => GroupChatScreen(
                                          currentUser: widget.currentUser!,
                                          groupId: groupId,
                                          initialGroup: group,
                                        ),
                                      ),
                                    );
                                    _loadGroups();
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border:
                                          Border.all(color: AppColors.stroke),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 26,
                                          backgroundColor: AppColors.pitch
                                              .withValues(alpha: 0.12),
                                          child: Icon(
                                            _getSportIcon(sport),
                                            color: AppColors.pitch,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 15,
                                                        color: AppColors.text,
                                                      ),
                                                    ),
                                                  ),
                                                  if (timeStr.isNotEmpty) ...[
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      timeStr,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: AppColors.muted,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                preview,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: AppColors.muted,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.pitch
                                                          .withValues(
                                                        alpha: 0.1,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        8,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '$sport • $memberCount players',
                                                      style: const TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            AppColors.pitchDark,
                                                      ),
                                                    ),
                                                  ),
                                                  if (isHost) ...[
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFFEF3C7,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: const Text(
                                                        'Host',
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: Color(
                                                            0xFF92400E,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: AppColors.muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
