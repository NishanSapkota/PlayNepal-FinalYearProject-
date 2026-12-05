import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../chat/screens/group_chat_screen.dart';

class ManageRequestsSheet extends StatefulWidget {
  const ManageRequestsSheet({
    super.key,
    required this.activityId,
    required this.activityTitle,
    required this.token,
    required this.totalSpots,
    required this.acceptedSpots,
    this.currentUser,
  });

  final int activityId;
  final String activityTitle;
  final String token;
  final int totalSpots;
  final int acceptedSpots;
  final AuthUser? currentUser;

  @override
  State<ManageRequestsSheet> createState() => _ManageRequestsSheetState();
}

class _ManageRequestsSheetState extends State<ManageRequestsSheet> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _requests = [];
  bool _hasChanges = false;
  int? _actioningRequestId;
  int? _chatGroupId;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await ApiService.getActivityRequests(
        activityId: widget.activityId,
        token: widget.token,
      );
      if (mounted) {
        setState(() {
          _requests = list;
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

  Future<void> _respond(int requestId, String status) async {
    setState(() => _actioningRequestId = requestId);

    try {
      final res = await ApiService.updateRequestStatus(
        activityId: widget.activityId,
        requestId: requestId,
        status: status,
        token: widget.token,
      );

      _hasChanges = true;

      if (!mounted) return;

      setState(() {
        final index =
            _requests.indexWhere((r) => r['request_id'] == requestId);
        if (index != -1) {
          _requests[index]['status'] = status;
        }
        if (res['chatGroupId'] != null) {
          _chatGroupId = int.tryParse(res['chatGroupId'].toString());
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              status == 'accepted' ? AppColors.pitch : AppColors.error,
          content: Text(
            status == 'accepted'
                ? 'Player accepted! Added to the match group chat.'
                : 'Player request declined.',
          ),
          duration: const Duration(seconds: 2),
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
        setState(() => _actioningRequestId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        // Can return whether changes occurred
      },
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: AppColors.sand,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.stroke,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Manage Join Requests',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.activityTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(_hasChanges),
                  ),
                ],
              ),
            ),
            if (widget.currentUser != null &&
                (_chatGroupId != null ||
                    _requests.any((r) => r['status'] == 'accepted')))
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.pitch,
                      side: const BorderSide(color: AppColors.pitch),
                      backgroundColor: AppColors.pitch.withValues(alpha: 0.06),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GroupChatScreen(
                            currentUser: widget.currentUser!,
                            groupId: _chatGroupId,
                            activityId: widget.activityId,
                            initialTitle: widget.activityTitle,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text(
                      'Open Match Group Chat',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            const Divider(color: AppColors.stroke, height: 20),

            // Body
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
                                  Icons.error_outline,
                                  color: AppColors.error,
                                  size: 40,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.text),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: _loadRequests,
                                  child: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _requests.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircleAvatar(
                                      radius: 36,
                                      backgroundColor: AppColors.stroke
                                          .withValues(alpha: 0.5),
                                      child: const Icon(
                                        Icons.person_outline,
                                        size: 40,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'No Requests Yet',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'When players ask to join your sports activity, their requests will appear here for you to accept or decline.',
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
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: _requests.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final req = _requests[index];
                                final requestId = req['request_id'] as int;
                                final name =
                                    req['full_name']?.toString() ?? 'Player';
                                final phone = req['phone']?.toString() ?? '';
                                final email = req['email']?.toString() ?? '';
                                final status =
                                    req['status']?.toString() ?? 'pending';
                                final isActioning =
                                    _actioningRequestId == requestId;

                                final initials = name
                                    .trim()
                                    .split(RegExp(r'\s+'))
                                    .take(2)
                                    .map((p) => p.isNotEmpty
                                        ? p[0].toUpperCase()
                                        : '')
                                    .join();

                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.stroke),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: AppColors.pitch
                                                .withValues(alpha: 0.15),
                                            foregroundColor: AppColors.pitch,
                                            child: Text(
                                              initials.isNotEmpty
                                                  ? initials
                                                  : 'P',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    color: AppColors.text,
                                                  ),
                                                ),
                                                if (phone.isNotEmpty)
                                                  Text(
                                                    phone,
                                                    style: const TextStyle(
                                                      color: AppColors.muted,
                                                      fontSize: 12,
                                                    ),
                                                  )
                                                else if (email.isNotEmpty)
                                                  Text(
                                                    email,
                                                    style: const TextStyle(
                                                      color: AppColors.muted,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          _StatusBadge(status: status),
                                        ],
                                      ),
                                      if (status == 'pending') ...[
                                        const SizedBox(height: 14),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      AppColors.error,
                                                  side: const BorderSide(
                                                    color: AppColors.error,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    vertical: 10,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      10,
                                                    ),
                                                  ),
                                                ),
                                                onPressed: isActioning
                                                    ? null
                                                    : () => _respond(
                                                          requestId,
                                                          'rejected',
                                                        ),
                                                icon: const Icon(
                                                  Icons.close,
                                                  size: 16,
                                                ),
                                                label: const Text('Decline'),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: FilledButton.icon(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.pitch,
                                                  foregroundColor: Colors.white,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    vertical: 10,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      10,
                                                    ),
                                                  ),
                                                ),
                                                onPressed: isActioning
                                                    ? null
                                                    : () => _respond(
                                                          requestId,
                                                          'accepted',
                                                        ),
                                                icon: isActioning
                                                    ? const SizedBox(
                                                        width: 14,
                                                        height: 14,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons.check,
                                                        size: 16,
                                                      ),
                                                label: const Text('Accept'),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'accepted':
        bg = AppColors.pitch.withValues(alpha: 0.12);
        fg = AppColors.pitch;
        label = 'Accepted';
        break;
      case 'rejected':
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        label = 'Declined';
        break;
      case 'pending':
      default:
        bg = Colors.amber.withValues(alpha: 0.15);
        fg = Colors.amber.shade900;
        label = 'Pending';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
