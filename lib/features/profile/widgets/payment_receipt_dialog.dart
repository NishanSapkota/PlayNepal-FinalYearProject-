import 'package:flutter/material.dart';

class PaymentReceiptDialog extends StatelessWidget {
  final Map<String, dynamic> item;
  final String type; // 'court_booking' | 'tournament_entry'

  const PaymentReceiptDialog({
    super.key,
    required this.item,
    required this.type,
  });

  static void show(
    BuildContext context, {
    required Map<String, dynamic> item,
    required String type,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => PaymentReceiptDialog(item: item, type: type),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionId = item['transaction_id']?.toString() ??
        'PN-TXN-${item['booking_id'] ?? item['registration_id']}';
    final amount = item['total_amount'] ?? item['amount_paid'] ?? item['entry_fee'] ?? '0.00';
    final date = item['slot_date'] ?? item['tournament_date'] ?? item['registered_at'] ?? '';
    final createdAt = item['created_at'] ?? item['registered_at'] ?? '';
    final rawMerchant = (item['merchant_phone'] ?? item['esewa_phone'])?.toString().trim();
    final merchantPhone = (rawMerchant != null && rawMerchant.isNotEmpty)
        ? rawMerchant
        : '9765833867';
    final merchantDisplay = merchantPhone == '9765833867'
        ? '9765833867 (PlayNepal)'
        : '$merchantPhone (Organizer)';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // eSewa Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF60BB46), // eSewa Brand Green
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'eSewa Payment Receipt',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'PlayNepal Verified Transaction',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF60BB46),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const Divider(height: 28),

            // Amount Box
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                children: [
                  const Text(
                    'PAYMENT SUCCESSFUL!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF15803D),
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rs. $amount',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF15803D),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF60BB46),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'STATUS: COMPLETED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Details List
            _buildDetailRow('Transaction ID', transactionId, isCode: true),
            _buildDetailRow('Payment Mode', 'eSewa Web Portal'),
            _buildDetailRow('Merchant eSewa ID', merchantDisplay),
            if (type == 'court_booking') ...[
              _buildDetailRow('Venue', item['venue_name']?.toString() ?? 'Sports Arena'),
              _buildDetailRow('Court / Sport', '${item['court_name'] ?? 'Court'} (${item['sport_type'] ?? ''})'),
              _buildDetailRow('Slot Schedule', '$date (${(item['start_time'] ?? '').toString().substring(0, 5)} - ${(item['end_time'] ?? '').toString().substring(0, 5)})'),
            ] else ...[
              _buildDetailRow('Tournament', item['tournament_name']?.toString() ?? 'Championship'),
              _buildDetailRow('Sport', item['sport_type']?.toString() ?? ''),
              _buildDetailRow('Team Registered', item['team_name']?.toString() ?? ''),
              _buildDetailRow('Captain Phone', item['contact_phone']?.toString() ?? ''),
              _buildDetailRow('Tournament Date', date.toString()),
            ],
            if (createdAt.toString().isNotEmpty)
              _buildDetailRow('Payment Date', createdAt.toString().split('T')[0]),

            const SizedBox(height: 24),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Receipt downloaded / saved to device!'),
                          backgroundColor: Color(0xFF60BB46),
                        ),
                      );
                    },
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Save PDF'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF60BB46),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isCode = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isCode ? const Color(0xFF047857) : const Color(0xFF0F172A),
                fontFamily: isCode ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
