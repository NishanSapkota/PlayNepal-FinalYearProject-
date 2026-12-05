import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({
    super.key,
    required this.currentUser,
    this.groupId,
    this.activityId,
    this.initialTitle,
    this.initialGroup,
    this.initialMessages,
    this.initialMembers,
  });

  final AuthUser currentUser;
  final int? groupId;
  final int? activityId;
  final String? initialTitle;
  final Map<String, dynamic>? initialGroup;
  final List<Map<String, dynamic>>? initialMessages;
  final List<Map<String, dynamic>>? initialMembers;

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int? _resolvedGroupId;
  Map<String, dynamic>? _group;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _messages = [];

  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _resolvedGroupId = widget.groupId;
    _group = widget.initialGroup;

    if (widget.initialMessages != null) {
      _messages = List<Map<String, dynamic>>.from(widget.initialMessages!);
      _members = List<Map<String, dynamic>>.from(widget.initialMembers ?? []);
      _isLoading = false;
    } else {
      _initChat();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _lastMessageId {
    if (_messages.isEmpty) return 0;
    final last = _messages.last['message_id'];
    return int.tryParse(last?.toString() ?? '0') ?? 0;
  }

  Future<void> _initChat() async {
    final token = widget.currentUser.token;
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please log in to join the match group chat.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Map<String, dynamic> details;
      if (_resolvedGroupId != null) {
        details = await ApiService.getChatGroupDetails(
          groupId: _resolvedGroupId!,
          token: token,
        );
      } else if (widget.activityId != null) {
        details = await ApiService.getGroupByActivity(
          activityId: widget.activityId!,
          token: token,
        );
      } else {
        throw Exception('No match or chat group specified.');
      }

      final groupData = details['group'] as Map<String, dynamic>?;
      final membersRaw = details['members'] as List<dynamic>? ?? [];
      final resolvedId = int.tryParse(groupData?['group_id']?.toString() ?? '');

      if (resolvedId == null) {
        throw Exception('Chat group not found.');
      }

      final msgs = await ApiService.getChatMessages(
        groupId: resolvedId,
        token: token,
      );

      if (!mounted) return;
      setState(() {
        _resolvedGroupId = resolvedId;
        _group = groupData;
        _members = membersRaw.map((m) => m as Map<String, dynamic>).toList();
        _messages = msgs;
        _isLoading = false;
      });

      _scrollToBottom();
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _pollNewMessages();
    });
  }

  Future<void> _pollNewMessages() async {
    final token = widget.currentUser.token;
    final groupId = _resolvedGroupId;
    if (!mounted || token == null || groupId == null) return;

    try {
      final newMsgs = await ApiService.getChatMessages(
        groupId: groupId,
        token: token,
        afterId: _lastMessageId,
      );

      if (!mounted || newMsgs.isEmpty) return;

      final existingIds = _messages.map((m) => m['message_id']).toSet();
      final filtered = newMsgs
          .where((m) => !existingIds.contains(m['message_id']))
          .toList();

      if (filtered.isNotEmpty) {
        setState(() {
          _messages.addAll(filtered);
        });
        _scrollToBottom();
      }
    } catch (_) {
      // Silently ignore transient polling failures
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    final token = widget.currentUser.token;
    final groupId = _resolvedGroupId;

    if (text.isEmpty || token == null || groupId == null || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final created = await ApiService.sendChatMessage(
        groupId: groupId,
        message: text,
        token: token,
      );

      if (!mounted) return;
      final existingIds = _messages.map((m) => m['message_id']).toSet();
      setState(() {
        if (!existingIds.contains(created['message_id'])) {
          _messages.add(created);
        }
        _isSending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      _messageController.text = text;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatMessageTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final hour = dt.hour == 0
          ? 12
          : dt.hour > 12
          ? dt.hour - 12
          : dt.hour;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  void _showMembersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Squad Members (${_members.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              if (_group != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_group!['sportHype'] ?? 'Match'} • ${_group!['activity_date'] ?? ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.pitchDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _group!['location']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _members.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final member = _members[index];
                    final name = member['full_name']?.toString() ?? 'Player';
                    final role = member['role']?.toString() ?? 'member';
                    final phone = member['phone']?.toString() ?? '';
                    final isHost = role == 'host';
                    final initials = name
                        .trim()
                        .split(RegExp(r'\s+'))
                        .take(2)
                        .map((p) => p.isNotEmpty ? p[0].toUpperCase() : '')
                        .join();

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AppColors.pitch.withValues(
                          alpha: 0.14,
                        ),
                        foregroundColor: AppColors.pitch,
                        child: Text(
                          initials.isNotEmpty ? initials : 'P',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: phone.isNotEmpty
                          ? Text(phone, style: const TextStyle(fontSize: 12))
                          : null,
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isHost
                              ? AppColors.pitch.withValues(alpha: 0.12)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isHost ? 'Host' : 'Player',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isHost ? AppColors.pitch : AppColors.muted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title =
        _group?['name']?.toString() ??
        widget.initialTitle ??
        'Match Group Chat';
    final sport = _group?['sport_type']?.toString();
    final location = _group?['location']?.toString();
    final subtitleParts = <String>[
      if (sport != null && sport.isNotEmpty) sport,
      if (_members.isNotEmpty) '${_members.length} members',
      if (location != null && location.isNotEmpty) location,
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            if (subtitleParts.isNotEmpty)
              Text(
                subtitleParts.join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          if (_members.isNotEmpty)
            IconButton(
              tooltip: 'Squad Members',
              onPressed: _showMembersSheet,
              icon: Badge(
                label: Text('${_members.length}'),
                backgroundColor: AppColors.pitch,
                child: const Icon(Icons.group_outlined, color: AppColors.text),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.pitch),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 48,
                            color: AppColors.muted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.text),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.pitch,
                            ),
                            onPressed: _initChat,
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: AppColors.pitch.withValues(
                              alpha: 0.12,
                            ),
                            child: const Icon(
                              Icons.forum_outlined,
                              size: 32,
                              color: AppColors.pitch,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Match Squad Ready!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Say hello to coordinate venue meeting point, timing, and team jerseys.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final type = msg['message_type']?.toString() ?? 'text';
                      if (type == 'system') {
                        return _buildSystemPill(
                          msg['message']?.toString() ?? '',
                        );
                      }

                      final isMe =
                          msg['sender_id']?.toString() == widget.currentUser.id;
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),

          // Input Bar
          if (_errorMessage == null && !_isLoading)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.stroke)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: 4,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Message your match squad...',
                          hintStyle: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.stroke,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.stroke,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(
                              color: AppColors.pitch,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.pitch,
                      child: IconButton(
                        onPressed: _isSending ? null : _sendMessage,
                        icon: _isSending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSystemPill(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe) {
    final senderName = msg['sender_name']?.toString() ?? 'Player';
    final text = msg['message']?.toString() ?? '';
    final timeStr = _formatMessageTime(msg['created_at']?.toString());
    final initial = senderName.trim().isNotEmpty
        ? senderName.trim()[0].toUpperCase()
        : 'P';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.pitch.withValues(alpha: 0.15),
              foregroundColor: AppColors.pitchDark,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? AppColors.pitch : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16),
                ),
                border: isMe ? null : Border.all(color: AppColors.stroke),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        senderName,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pitchDark,
                        ),
                      ),
                    ),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      color: isMe ? Colors.white : AppColors.text,
                      height: 1.35,
                    ),
                  ),
                  if (timeStr.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: isMe
                              ? Colors.white.withValues(alpha: 0.78)
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
