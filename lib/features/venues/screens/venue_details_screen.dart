import 'package:flutter/material.dart';

import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../profile/widgets/payment_receipt_dialog.dart';
import '../../profile/widgets/esewa_payment_sheet.dart';

class VenueDetailsScreen extends StatefulWidget {
  final int venueId;
  final AuthUser? currentUser;

  const VenueDetailsScreen({
    super.key,
    required this.venueId,
    this.currentUser,
  });

  @override
  State<VenueDetailsScreen> createState() => _VenueDetailsScreenState();
}

class _VenueDetailsScreenState extends State<VenueDetailsScreen> {
  bool _isLoadingVenue = true;
  bool _isLoadingSlots = false;
  String? _errorMessage;

  Map<String, dynamic>? _venue;
  Map<String, dynamic>? _selectedCourt;
  String _selectedDate = DateTime.now().toIso8601String().split('T')[0];
  List<Map<String, dynamic>> _slots = [];

  @override
  void initState() {
    super.initState();
    _loadVenue();
  }

  Future<void> _loadVenue() async {
    setState(() {
      _isLoadingVenue = true;
      _errorMessage = null;
    });

    try {
      final venueData = await ApiService.getVenueDetails(widget.venueId);
      if (mounted) {
        setState(() {
          _venue = venueData;
          _isLoadingVenue = false;
          final courts = venueData['courts'] as List<dynamic>? ?? [];
          if (courts.isNotEmpty) {
            _selectedCourt = courts[0] as Map<String, dynamic>;
          }
        });

        if (_selectedCourt != null) {
          final courtId = _selectedCourt!['court_id'] is int
              ? _selectedCourt!['court_id'] as int
              : int.parse(_selectedCourt!['court_id'].toString());
          _loadSlots(courtId, _selectedDate);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoadingVenue = false;
        });
      }
    }
  }

  Future<void> _loadSlots(int courtId, String date) async {
    setState(() {
      _isLoadingSlots = true;
    });

    try {
      final slots = await ApiService.getCourtSlots(courtId: courtId, date: date);
      if (mounted) {
        setState(() {
          _slots = slots;
          _isLoadingSlots = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSlots = false;
        });
      }
    }
  }

  void _onCourtSelected(Map<String, dynamic> court) {
    setState(() {
      _selectedCourt = court;
    });
    final courtId = court['court_id'] is int
        ? court['court_id'] as int
        : int.parse(court['court_id'].toString());
    _loadSlots(courtId, _selectedDate);
  }

  void _onDatePicked() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_selectedDate),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF10B981),
              onPrimary: Colors.white,
              onSurface: Color(0xFF0F172A),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted = picked.toIso8601String().split('T')[0];
      setState(() {
        _selectedDate = formatted;
      });
      if (_selectedCourt != null) {
        final courtId = _selectedCourt!['court_id'] is int
            ? _selectedCourt!['court_id'] as int
            : int.parse(_selectedCourt!['court_id'].toString());
        _loadSlots(courtId, formatted);
      }
    }
  }

  void _confirmSlotBooking(Map<String, dynamic> slot) async {
    if (widget.currentUser?.token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to book a court slot.'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    final price = double.tryParse((_selectedCourt?['price_per_hour'] ?? 0).toString()) ?? 0.0;
    final slotId = slot['slot_id'] is int
        ? slot['slot_id'] as int
        : int.parse(slot['slot_id'].toString());
    final startTime = (slot['start_time'] ?? '').toString().substring(0, 5);
    final endTime = (slot['end_time'] ?? '').toString().substring(0, 5);
    final courtName = _selectedCourt?['name']?.toString() ?? 'Court';
    final venueName = _venue?['name']?.toString() ?? 'Sports Arena';
    final rawVenueContact = _venue?['contact']?.toString().trim();
    final merchantPhone = (rawVenueContact != null && rawVenueContact.isNotEmpty)
        ? rawVenueContact
        : '9765833867';

    // Show eSewa Web Portal Checkout Sheet
    await EsewaPaymentSheet.show(
      context,
      title: '$courtName ($venueName)',
      subtitle: 'Date: $_selectedDate ($startTime - $endTime)',
      amount: price,
      merchantPhone: merchantPhone,
      token: widget.currentUser!.token!,
      paymentType: 'court_booking',
      referenceId: slotId,
      onPaymentConfirmed: (transactionId, esewaRefId) async {
        final res = await ApiService.bookSlot(
          slotId: slotId,
          token: widget.currentUser!.token!,
          transactionId: transactionId,
          esewaRefId: esewaRefId,
          merchantPhone: merchantPhone,
        );

        if (mounted) {
          final courtId = _selectedCourt!['court_id'] is int
              ? _selectedCourt!['court_id'] as int
              : int.parse(_selectedCourt!['court_id'].toString());
          _loadSlots(courtId, _selectedDate);

          // Show formal PlayNepal eSewa Payment Receipt
          final receiptItem = {
            'booking_id': res['bookingId'],
            'transaction_id': res['transactionId'] ?? transactionId,
            'merchant_phone': merchantPhone,
            'venue_name': venueName,
            'court_name': courtName,
            'sport_type': _selectedCourt?['sport_type'] ?? 'Sports',
            'slot_date': _selectedDate,
            'start_time': slot['start_time'],
            'end_time': slot['end_time'],
            'total_amount': price.toStringAsFixed(2),
            'status': 'confirmed',
            'created_at': DateTime.now().toIso8601String(),
          };

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment Successful! Court slot booked via eSewa.'),
              backgroundColor: Color(0xFF60BB46),
            ),
          );

          PaymentReceiptDialog.show(
            context,
            item: receiptItem,
            type: 'court_booking',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingVenue) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF10B981)),
        ),
      );
    }

    if (_errorMessage != null || _venue == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Venue Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(_errorMessage ?? 'Venue not found'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loadVenue,
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final courts = _venue!['courts'] as List<dynamic>? ?? [];
    final imageUrl = ApiConfig.resolveImageUrl(_venue!['image_url']?.toString());

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Sliver App Bar with Image
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: const Color(0xFF0F172A),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                _venue!['name']?.toString() ?? '',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
                ),
              ),
              background: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF0F172A),
                  child: const Center(
                    child: Icon(Icons.stadium, size: 64, color: Colors.white54),
                  ),
                ),
              ),
            ),
          ),

          // Venue Details & Booking
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 16, color: Color(0xFF10B981)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _venue!['location']?.toString() ?? '',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF334155),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 16, color: Color(0xFF10B981)),
                            const SizedBox(width: 6),
                            Text(
                              'Contact: ${_venue!['contact'] ?? ''}',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                            ),
                            const Spacer(),
                            const Icon(Icons.access_time, size: 16, color: Color(0xFF10B981)),
                            const SizedBox(width: 4),
                            Text(
                              '${_venue!['opening_time']?.toString().substring(0, 5) ?? '06:00'} - ${_venue!['closing_time']?.toString().substring(0, 5) ?? '22:00'}',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                        if (_venue!['description'] != null &&
                            _venue!['description'].toString().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 10),
                          Text(
                            _venue!['description'].toString(),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF475569),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Court Selection
                  const Text(
                    'Select Court / Ground',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),

                  if (courts.isEmpty)
                    const Text('No courts listed for this venue yet.')
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: courts.map((c) {
                          final court = c as Map<String, dynamic>;
                          final isSelected =
                              _selectedCourt?['court_id'] == court['court_id'];
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: InkWell(
                              onTap: () => _onCourtSelected(court),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFECFDF5) : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFE2E8F0),
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      court['name']?.toString() ?? '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: isSelected
                                            ? const Color(0xFF047857)
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${court['sport_type']} • Rs. ${court['price_per_hour']}/hr',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isSelected
                                            ? const Color(0xFF059669)
                                            : const Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Date Selection Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Available Time Slots',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Date: $_selectedDate',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: _onDatePicked,
                        icon: const Icon(Icons.calendar_month, size: 16),
                        label: const Text('Change Date'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF10B981),
                          side: const BorderSide(color: Color(0xFF10B981)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Slots Grid
                  if (_isLoadingSlots)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(color: Color(0xFF10B981)),
                      ),
                    )
                  else if (_slots.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.event_busy, size: 40, color: Colors.grey),
                          SizedBox(height: 8),
                          Text(
                            'No slots generated for this date yet.',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'The venue owner has not scheduled time slots for this date.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.3,
                      ),
                      itemCount: _slots.length,
                      itemBuilder: (context, index) {
                        final slot = _slots[index];
                        final isAvailable = slot['is_available'] == 1;
                        final start = (slot['start_time'] ?? '').toString().substring(0, 5);
                        final end = (slot['end_time'] ?? '').toString().substring(0, 5);

                        return InkWell(
                          onTap: isAvailable ? () => _confirmSlotBooking(slot) : null,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isAvailable ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isAvailable
                                    ? const Color(0xFFA7F3D0)
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$start - $end',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: isAvailable
                                        ? const Color(0xFF065F46)
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAvailable ? 'Book Slot (Tap)' : 'Booked',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isAvailable
                                        ? const Color(0xFF047857)
                                        : const Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
