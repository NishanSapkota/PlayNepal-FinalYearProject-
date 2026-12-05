import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playnepal/core/theme/app_theme.dart';
import 'package:playnepal/features/profile/widgets/payment_receipt_dialog.dart';
import 'package:playnepal/features/profile/widgets/esewa_payment_sheet.dart';

void main() {
  group('Payment and Receipt Widget Tests', () {
    testWidgets('PaymentReceiptDialog renders court booking receipt with eSewa merchant info',
        (tester) async {
      final item = {
        'booking_id': 101,
        'transaction_id': 'PN-TXN-20261121-7788',
        'venue_name': 'Kathmandu Futsal Arena',
        'court_name': 'Pitch A',
        'slot_date': '2026-11-25',
        'start_time': '10:00:00',
        'end_time': '11:00:00',
        'total_amount': '1400.00',
        'payment_status': 'paid',
        'status': 'confirmed',
        'payment_method': 'esewa',
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: PaymentReceiptDialog(
              item: item,
              type: 'court_booking',
            ),
          ),
        ),
      );

      expect(find.text('eSewa Payment Receipt'), findsOneWidget);
      expect(find.text('PlayNepal Verified Transaction'), findsOneWidget);
      expect(find.text('Kathmandu Futsal Arena'), findsOneWidget);
      expect(find.text('PN-TXN-20261121-7788'), findsOneWidget);
      expect(find.text('Rs. 1400.00'), findsOneWidget);
      expect(find.text('9765833867 (PlayNepal)'), findsOneWidget);
      expect(find.text('STATUS: COMPLETED'), findsOneWidget);
    });

    testWidgets('PaymentReceiptDialog renders tournament entry receipt with organizer eSewa number',
        (tester) async {
      final item = {
        'registration_id': 202,
        'transaction_id': 'PN-TXN-20261121-9922',
        'merchant_phone': '9811223344',
        'tournament_name': 'Pokhara Open Championship',
        'team_name': 'Himalayan Strikers',
        'sport_type': 'Football',
        'contact_phone': '9801234567',
        'tournament_date': '2026-12-01',
        'entry_fee': '5000.00',
        'status': 'registered',
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: PaymentReceiptDialog(
              item: item,
              type: 'tournament_entry',
            ),
          ),
        ),
      );

      expect(find.text('eSewa Payment Receipt'), findsOneWidget);
      expect(find.text('PAYMENT SUCCESSFUL!'), findsOneWidget);
      expect(find.text('Pokhara Open Championship'), findsOneWidget);
      expect(find.text('Himalayan Strikers'), findsOneWidget);
      expect(find.text('Rs. 5000.00'), findsOneWidget);
      expect(find.text('9811223344 (Organizer)'), findsOneWidget);
    });

    testWidgets('EsewaPaymentSheet renders eSewa checkout with PlayNepal recipient',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: EsewaPaymentSheet(
                title: 'Kathmandu Futsal Arena',
                subtitle: 'Court Slot Booking (10:00 - 11:00)',
                amount: 1400.0,
                merchantPhone: '9765833867',
                onPaymentConfirmed: (txnId, refId) async {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('eSewa Pay'), findsOneWidget);
      expect(find.text('PlayNepal Official Gateway'), findsOneWidget);
      expect(find.text('Kathmandu Futsal Arena'), findsOneWidget);
      expect(find.text('9765833867'), findsOneWidget);
      expect(find.text('NPR 1400.00'), findsOneWidget);
      expect(find.text('Pay NPR 1400 with eSewa'), findsOneWidget);
    });
  });
}
