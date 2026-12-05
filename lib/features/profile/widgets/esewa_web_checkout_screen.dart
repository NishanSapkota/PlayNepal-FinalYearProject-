import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../auth/services/api_service.dart';

class EsewaWebCheckoutScreen extends StatefulWidget {
  const EsewaWebCheckoutScreen({
    super.key,
    required this.checkoutUrl,
    required this.transactionId,
    required this.amount,
    required this.merchantPhone,
    required this.title,
    required this.token,
  });

  final String checkoutUrl;
  final String transactionId;
  final double amount;
  final String merchantPhone;
  final String title;
  final String token;

  @override
  State<EsewaWebCheckoutScreen> createState() => _EsewaWebCheckoutScreenState();
}

class _EsewaWebCheckoutScreenState extends State<EsewaWebCheckoutScreen> {
  late final WebViewController _controller;
  double _progress = 0.0;
  bool _handledResult = false;
  String? _webError;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF8FAFC))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _progress = progress / 100.0);
            }
          },
          onNavigationRequest: (request) {
            if (_checkCallbackUrl(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageFinished: (url) {
            _checkCallbackUrl(url);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true && !_handledResult) {
              setState(() {
                _webError = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  bool _checkCallbackUrl(String url) {
    if (_handledResult) return true;

    if (url.contains('/api/payments/esewa-success')) {
      _handledResult = true;
      _finalizeSuccess(url);
      return true;
    }

    if (url.contains('/api/payments/esewa-failure')) {
      _handledResult = true;
      if (mounted) {
        Navigator.of(context).pop(<String, dynamic>{
          'success': false,
          'error': 'eSewa payment was cancelled or declined.',
        });
      }
      return true;
    }

    return false;
  }

  Future<void> _finalizeSuccess(String callbackUrl) async {
    String esewaRefId = 'ESEWA-WEB-${DateTime.now().millisecondsSinceEpoch}';

    try {
      // 1. Try decoding ?data=<base64> directly from the eSewa callback URL
      final uri = Uri.parse(callbackUrl);
      final rawData = uri.queryParameters['data'];
      if (rawData != null && rawData.isNotEmpty) {
        final decodedStr = utf8.decode(base64Decode(rawData));
        final jsonMap = jsonDecode(decodedStr) as Map<String, dynamic>;
        if (jsonMap['transaction_code'] != null) {
          esewaRefId = jsonMap['transaction_code'].toString();
        }
      } else {
        // 2. Otherwise query backend session status
        final statusRes = await ApiService.getEsewaStatus(
          transactionId: widget.transactionId,
          token: widget.token,
        );
        if (statusRes['esewaRefId'] != null) {
          esewaRefId = statusRes['esewaRefId'].toString();
        }
      }
    } catch (_) {
      // Keep generated fallback reference ID if backend poll isn't available
    }

    if (mounted) {
      Navigator.of(context).pop(<String, dynamic>{
        'success': true,
        'transactionId': widget.transactionId,
        'esewaRefId': esewaRefId,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF60BB46),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'eSewa Web Portal',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'Official eSewa ePay Checkout',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(<String, dynamic>{
            'success': false,
            'error': 'Payment cancelled.',
          }),
        ),
        actions: [
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _webError = null);
              _controller.reload();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Recipient & Sandbox Info Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFFF0FDF4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Host eSewa ID: ${widget.merchantPhone}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF166534),
                      ),
                    ),
                    Text(
                      'NPR ${widget.amount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'eSewa Test Login: 9806800001 | MPIN: 1122 | OTP: 123456',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          if (_progress < 1.0 && _webError == null)
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: const Color(0xFFDCFCE7),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF60BB46)),
              minHeight: 3,
            ),

          Expanded(
            child: _webError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_outlined,
                            size: 48,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to Load eSewa Web Portal',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _webError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: () {
                              setState(() => _webError = null);
                              _controller.loadRequest(Uri.parse(widget.checkoutUrl));
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF60BB46),
                            ),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry eSewa Portal'),
                          ),
                        ],
                      ),
                    ),
                  )
                : WebViewWidget(controller: _controller),
          ),
        ],
      ),
    );
  }
}
