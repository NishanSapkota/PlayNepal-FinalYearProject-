import 'package:flutter/material.dart';

import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../profile/widgets/payment_receipt_dialog.dart';
import '../../profile/widgets/esewa_payment_sheet.dart';

class TournamentDiscoveryScreen extends StatefulWidget {
  final AuthUser? currentUser;

  const TournamentDiscoveryScreen({
    super.key,
    this.currentUser,
  });

  @override
  State<TournamentDiscoveryScreen> createState() =>
      _TournamentDiscoveryScreenState();
}

class _TournamentDiscoveryScreenState extends State<TournamentDiscoveryScreen> {
  final List<String> _sports = const [
    'All',
    'Futsal',
    'Football',
    'Cricket',
    'Basketball',
    'Volleyball',
    'Badminton',
  ];

  String _selectedSport = 'All';
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _tournaments = [];

  @override
  void initState() {
    super.initState();
    _loadTournaments();
  }

  Future<void> _loadTournaments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await ApiService.getTournaments(
        sport: _selectedSport == 'All' ? null : _selectedSport,
        token: widget.currentUser?.token,
      );
      if (mounted) {
        setState(() {
          _tournaments = list;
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

  void _onSportSelected(String sport) {
    if (_selectedSport == sport) return;
    setState(() {
      _selectedSport = sport;
    });
    _loadTournaments();
  }

  void _openRegistrationDialog(Map<String, dynamic> tournament) {
    final teamNameController = TextEditingController();
    final phoneController =
        TextEditingController(text: widget.currentUser?.phone ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Register for ${tournament['name']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Entry Fee: Rs. ${tournament['entry_fee']} • Deadline: ${tournament['reg_deadline']}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Divider(height: 24),
                    TextFormField(
                      controller: teamNameController,
                      decoration: const InputDecoration(
                        labelText: 'Team / Club Name *',
                        hintText: 'e.g. Kathmandu Strikers FC',
                        prefixIcon: Icon(Icons.groups),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter team name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Captain / Contact Phone *',
                        hintText: '+977...',
                        prefixIcon: Icon(Icons.phone),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter contact phone';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final navigator = Navigator.of(modalCtx);
                                final messenger = ScaffoldMessenger.of(context);
                                final entryFee = double.tryParse((tournament['entry_fee'] ?? 0).toString()) ?? 0.0;
                                final tournId = tournament['tournament_id'] is int
                                    ? tournament['tournament_id'] as int
                                    : int.parse(tournament['tournament_id'].toString());
                                final hostEsewaPhone =
                                    (tournament['esewa_phone']?.toString().trim().isNotEmpty == true)
                                        ? tournament['esewa_phone'].toString().trim()
                                        : '9765833867';
                                final teamName = teamNameController.text.trim();
                                final contactPhone = phoneController.text.trim();

                                navigator.pop(); // Close team form

                                if (entryFee > 0) {
                                  // Prompt eSewa Web Portal Payment using Organizer's eSewa Number
                                  await EsewaPaymentSheet.show(
                                    context,
                                    title: '${tournament['name']}',
                                    subtitle: 'Team Registration: $teamName',
                                    amount: entryFee,
                                    merchantPhone: hostEsewaPhone,
                                    token: widget.currentUser!.token!,
                                    paymentType: 'tournament_entry',
                                    referenceId: tournId,
                                    onPaymentConfirmed: (transactionId, esewaRefId) async {
                                      final res = await ApiService.registerForTournament(
                                        tournamentId: tournId,
                                        teamName: teamName,
                                        contactPhone: contactPhone,
                                        token: widget.currentUser!.token!,
                                        transactionId: transactionId,
                                        esewaRefId: esewaRefId,
                                        merchantPhone: hostEsewaPhone,
                                      );

                                      if (mounted) {
                                        _loadTournaments();
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Payment Successful! Entry fee paid via eSewa.',
                                            ),
                                            backgroundColor: Color(0xFF60BB46),
                                          ),
                                        );

                                        final receiptItem = {
                                          'registration_id': res['registrationId'],
                                          'transaction_id': res['transactionId'] ?? transactionId,
                                          'merchant_phone': res['merchantPhone'] ?? hostEsewaPhone,
                                          'tournament_name': tournament['name'],
                                          'sport_type': tournament['sport_type'],
                                          'team_name': teamName,
                                          'contact_phone': contactPhone,
                                          'entry_fee': entryFee.toStringAsFixed(2),
                                          'tournament_date': tournament['tournament_date'],
                                          'status': 'registered',
                                          'registered_at': DateTime.now().toIso8601String(),
                                        };

                                        PaymentReceiptDialog.show(
                                          context,
                                          item: receiptItem,
                                          type: 'tournament_entry',
                                        );
                                      }
                                    },
                                  );
                                } else {
                                  // Free tournament
                                  try {
                                    await ApiService.registerForTournament(
                                      tournamentId: tournId,
                                      teamName: teamName,
                                      contactPhone: contactPhone,
                                      token: widget.currentUser!.token!,
                                    );
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Team registered successfully!'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                      _loadTournaments();
                                    }
                                  } catch (e) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(e.toString().replaceFirst('Exception: ', '')),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: const Color(0xFF60BB46),
                        ),
                        child: Text(
                          isSubmitting ? 'Registering...' : 'Pay with eSewa & Register',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadTournaments,
        color: const Color(0xFF10B981),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.emoji_events,
                            color: Color(0xFF047857),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tournament Discovery',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Compete in official tournaments across Nepal',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _sports.map((sport) {
                          final isSelected = _selectedSport == sport;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(sport),
                              selected: isSelected,
                              onSelected: (_) => _onSportSelected(sport),
                              selectedColor: const Color(0xFF10B981),
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : const Color(0xFF334155),
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                fontSize: 13,
                              ),
                              backgroundColor: const Color(0xFFF1F5F9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? const Color(0xFF10B981)
                                      : Colors.transparent,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF10B981)),
                ),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _loadTournaments,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_tournaments.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sports_soccer_outlined,
                          size: 56,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No ${_selectedSport == 'All' ? '' : _selectedSport} Tournaments Found',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Check back soon or select another sport category.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = _tournaments[index];
                      return _buildTournamentCard(item);
                    },
                    childCount: _tournaments.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentCard(Map<String, dynamic> tourn) {
    final bannerUrl = ApiConfig.resolveImageUrl(tourn['banner_url']?.toString());
    final myStatus = tourn['my_registration_status']?.toString();
    final registeredCount = tourn['registered_teams_count'] ?? 0;
    final maxTeams = tourn['max_teams'] ?? 16;
    final isFull = registeredCount >= maxTeams;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                Image.network(
                  bannerUrl,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 160,
                    color: const Color(0xFF0F172A),
                    child: const Center(
                      child: Icon(Icons.emoji_events, size: 48, color: Colors.white54),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tourn['sport_type']?.toString().toUpperCase() ?? 'SPORT',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Rs. ${tourn['entry_fee'] ?? '0'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tourn['name']?.toString() ?? 'Tournament',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),

                // Location & Venue
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        tourn['location']?.toString() ?? 'Nepal',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Date & Deadline
                Row(
                  children: [
                    const Icon(Icons.event, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Text(
                      'Tournament: ${tourn['tournament_date'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.timer_outlined, size: 15, color: Color(0xFFD97706)),
                    const SizedBox(width: 4),
                    Text(
                      'Reg Deadline: ${tourn['reg_deadline'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD97706),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),

                if (tourn['description'] != null &&
                    tourn['description'].toString().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    tourn['description'].toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      height: 1.4,
                    ),
                  ),
                ],

                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Bottom row: Team slots progress & Register button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$registeredCount / $maxTeams Teams',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Registered',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),

                    if (myStatus == 'confirmed')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle, size: 16, color: Color(0xFF047857)),
                            SizedBox(width: 6),
                            Text(
                              'Confirmed Team',
                              style: TextStyle(
                                color: Color(0xFF047857),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (myStatus == 'registered')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.hourglass_top, size: 16, color: Color(0xFFB45309)),
                            SizedBox(width: 6),
                            Text(
                              'Pending Approval',
                              style: TextStyle(
                                color: Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (isFull)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Tournament Full',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => _openRegistrationDialog(tourn),
                        icon: const Icon(Icons.how_to_reg, size: 16),
                        label: const Text('Register Team'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          minimumSize: const Size(0, 36),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
