import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/payment_manager.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.baseUrl,
    required this.returnUrl,
    required this.amount,
    required this.orderId,
    this.description,
    this.customerEmail,
  });

  final String baseUrl;
  final String returnUrl;
  final int amount;
  final String orderId;
  final String? description;
  final String? customerEmail;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final PaymentManager _pm;
  String? _status;
  bool _loading = false;
  String? _paymentUrl;
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _pm = PaymentManager(baseUrl: widget.baseUrl, returnUrl: widget.returnUrl);
    _controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageStarted: (url) {
                if (url.startsWith(widget.returnUrl)) {
                  _handleReturned();
                }
              },
            ),
          );
  }

  Future<void> _startPayment() async {
    // Демо-режим: если baseUrl не настроен, смоделируем успешную оплату
    if (widget.baseUrl.contains('your-backend.example.com')) {
      setState(() {
        _loading = true;
        _status = 'Демо-оплата...';
      });
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      Navigator.of(context).pop(
        const PaymentResult(success: true, message: 'Оплата (демо) успешна'),
      );
      return;
    }

    setState(() {
      _loading = true;
      _status = 'Регистрирую заказ...';
    });

    try {
      final reg = await _pm.registerOrder(
        orderId: widget.orderId,
        amountInKopecks: widget.amount,
        description: widget.description,
        customerEmail: widget.customerEmail,
      );

      if (!mounted) return;
      setState(() {
        _paymentUrl = reg.formUrl;
        _status = 'Открываю страницу оплаты...';
      });
      await _controller.loadRequest(Uri.parse(reg.formUrl));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = 'Ошибка регистрации: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleReturned() async {
    setState(() {
      _status = 'Проверяю статус платежа...';
    });
    final res = await _pm.fetchStatus(widget.orderId);
    if (!mounted) return;
    setState(() {
      _status = res.message;
    });
    if (res.success) {
      Navigator.of(context).pop(res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amountRub = (widget.amount / 100).toStringAsFixed(2);

    return Scaffold(
      appBar: AppBar(title: const Text('Оплата')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Сумма: $amountRub ₽',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'OrderId: ${widget.orderId}',
                  style: const TextStyle(color: Colors.black54),
                ),
                if (widget.description != null) ...[
                  const SizedBox(height: 6),
                  Text(widget.description!),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _startPayment,
                    child: Text(_loading ? 'Подождите...' : 'Оплатить'),
                  ),
                ),
                const SizedBox(height: 8),
                if (_status != null)
                  Text(_status!, style: const TextStyle(color: Colors.black87)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child:
                _paymentUrl == null
                    ? const Center(child: Text('Страница оплаты не открыта'))
                    : WebViewWidget(controller: _controller),
          ),
        ],
      ),
    );
  }
}
