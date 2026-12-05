import 'package:flutter/material.dart';

import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../widgets/payment_receipt_dialog.dart';

class MyBookingsScreen extends StatefulWidget {
  final AuthUser? currentUser;
  final int initialTabIndex;

  const MyBookingsScreen({
    super.key,
    this.currentUser,
    this.initialTabIndex = 0,
  });

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoadingBookings = true;
  bool _isLoadingTournaments = true;
  String? _bookingsError;
  String? _tournamentsError;

  List<Map<String, dynamic>> _bookings = [];
  List<Map<String, dynamic>> _tournaments = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    _loadBookings();
    _loadTournaments();
  }

  Future<void> _loadBookings() async {
    if (widget.currentUser?.token == null) return;
    setState(() {
      _isLoadingBookings = true;
      _bookingsError = null;
    });

    try {
      final list = await ApiService.getMyBookings(
        token: widget.currentUser!.token!,
      );
      if (mounted) {
        setState(() {
          _bookings = list;
          _isLoadingBookings = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _bookingsError = e.toString().replaceFirst('Exception: ', '');
          _isLoadingBookings = false;
        });
      }
    }
  }

  Future<void> _loadTournaments() async {
    if (widget.currentUser?.token == null) return;
    setState(() {
      _isLoadingTournaments = true;
      _tournamentsError = null;
    });

    try {
      final list = await ApiService.getMyTournamentRegistrations(
        token: widget.currentUser!.token!,
      );
      if (mounted) {
        setState(() {
          _tournaments = list;
          _isLoadingTournaments = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _tournamentsError = e.toString().replaceFirst('Exception: ', '');
          _isLoadingTournaments = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'My Bookings & Registrations',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF10B981),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF10B981),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          tabs: [
            Tab(
              icon: const Icon(Icons.stadium_outlined),
              text: 'Court Bookings (${_bookings.length})',
            ),
            Tab(
              icon: const Icon(Icons.emoji_events_outlined),
              text: 'Tournaments (${_tournaments.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBookingsTab(),
          _buildTournamentsTab(),
        ],
      ),
    );
  }

  Widget _buildBookingsTab() {
    if (_isLoadingBookings) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF10B981)),
      );
    }

    if (_bookingsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_bookingsError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadBookings,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today_outlined, size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              const Text(
                'No Court Bookings Yet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Discover sports venues and book hourly court slots with eSewa payment.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBookings,
      color: const Color(0xFF10B981),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _bookings.length,
        itemBuilder: (context, index) {
          final b = _bookings[index];
          final startTime = (b['start_time'] ?? '').toString().substring(0, 5);
          final endTime = (b['end_time'] ?? '').toString().substring(0, 5);
          final isConfirmed = b['status'] == 'confirmed';
          final txnId = b['transaction_id'] ?? 'PN-TXN-${b['booking_id']}';

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (b['sport_type'] ?? 'FUTSAL').toString().toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF047857),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isConfirmed ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isConfirmed ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
                        ),
                      ),
                      child: Text(
                        isConfirmed ? 'CONFIRMED' : 'CANCELLED',
                        style: TextStyle(
                          color: isConfirmed ? const Color(0xFF047857) : Colors.red,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text(
                  b['court_name'] ?? 'Court',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  b['venue_name'] ?? 'Venue',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    const Icon(Icons.calendar_month, size: 15, color: Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    Text(
                      '${b['slot_date']} • $startTime - $endTime',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                Row(
                  children: [
                    const Icon(Icons.location_on, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        b['venue_location'] ?? 'Nepal',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const Divider(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF60BB46),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'Paid via eSewa (9765833867)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF60BB46),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rs. ${b['total_amount']}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),

                    OutlinedButton.icon(
                      onPressed: () {
                        PaymentReceiptDialog.show(
                          context,
                          item: b,
                          type: 'court_booking',
                        );
                      },
                      icon: const Icon(Icons.receipt_long, size: 16),
                      label: const Text('View Receipt'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF60BB46),
                        side: const BorderSide(color: Color(0xFF60BB46)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTournamentsTab() {
    if (_isLoadingTournaments) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF10B981)),
      );
    }

    if (_tournamentsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_tournamentsError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadTournaments,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_tournaments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events_outlined, size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              const Text(
                'No Tournament Registrations',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Discover upcoming tournaments and register your team with eSewa entry fee payment.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTournaments,
      color: const Color(0xFF10B981),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _tournaments.length,
        itemBuilder: (context, index) {
          final t = _tournaments[index];
          final status = t['status']?.toString() ?? 'registered';
          final isConfirmed = status == 'confirmed';
          final isDeclined = status == 'cancelled';
          final fee = t['entry_fee'] ?? t['amount_paid'] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (t['sport_type'] ?? 'SPORT').toString().toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF047857),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isConfirmed
                            ? const Color(0xFFECFDF5)
                            : isDeclined
                                ? const Color(0xFFFEF2F2)
                                : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isConfirmed
                              ? const Color(0xFFA7F3D0)
                              : isDeclined
                                  ? const Color(0xFFFECACA)
                                  : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        isConfirmed
                            ? 'CONFIRMED TEAM'
                            : isDeclined
                                ? 'DECLINED'
                                : 'PENDING APPROVAL',
                        style: TextStyle(
                          color: isConfirmed
                              ? const Color(0xFF047857)
                              : isDeclined
                                  ? Colors.red
                                  : const Color(0xFFB45309),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text(
                  t['tournament_name'] ?? 'Tournament',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),

                Text(
                  'Team: ${t['team_name']}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(Icons.calendar_month, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 6),
                    Text(
                      'Match Date: ${t['tournament_date'] ?? ''}',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 6),
                    Text(
                      'Captain: ${t['contact_phone'] ?? ''}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),

                const Divider(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF60BB46),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'Paid via eSewa (9765833867)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF60BB46),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Entry Fee: Rs. $fee',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),

                    OutlinedButton.icon(
                      onPressed: () {
                        PaymentReceiptDialog.show(
                          context,
                          item: t,
                          type: 'tournament_entry',
                        );
                      },
                      icon: const Icon(Icons.receipt_long, size: 16),
                      label: const Text('View Receipt'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF60BB46),
                        side: const BorderSide(color: Color(0xFF60BB46)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
