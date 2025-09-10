import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;

class PaymentResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const PaymentResult({
    required this.success,
    required this.message,
    this.data,
  });
}

/// Интеграция с эквайрингом Альфа-Банк через ваш бэкенд.
///
/// ВНИМАНИЕ: Для безопасности регистрация заказа в шлюзе Альфа-Банка
/// должна происходить ТОЛЬКО на сервере (нужны merchant login/password).
/// Этот менеджер ожидает на вашем сервере простые endpoints:
///  - POST {baseUrl}/alfa/register {amount, orderId, description, returnUrl, email}
///      -> {formUrl, orderId}
///  - GET  {baseUrl}/alfa/status?orderId=...
///      -> {paid: true/false, orderStatus, errorMessage?}
class PaymentManager {
  final String baseUrl; // базовый URL вашего бэкенда
  final String returnUrl; // URL возврата, настроенный в ЛК Альфа-Банка

  const PaymentManager({required this.baseUrl, required this.returnUrl});

  Future<({String formUrl, String orderId})> registerOrder({
    required String orderId,
    required int amountInKopecks,
    String? description,
    String? customerEmail,
  }) async {
    final uri = Uri.parse('$baseUrl/alfa/register');
    final body = {
      'orderId': orderId,
      'amount': amountInKopecks,
      'description': description,
      'returnUrl': returnUrl,
      'email': customerEmail,
    }..removeWhere((k, v) => v == null);

    final res = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (res.statusCode < 200 || res.statusCode > 299) {
      throw Exception('register failed: ${res.statusCode} ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final formUrl = (json['formUrl'] ?? json['paymentUrl']) as String?;
    final oid = (json['orderId'] ?? orderId) as String?;
    if (formUrl == null || oid == null) {
      throw Exception('Invalid register response: ${res.body}');
    }
    return (formUrl: formUrl, orderId: oid);
  }

  Future<PaymentResult> fetchStatus(String orderId) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/alfa/status',
      ).replace(queryParameters: {'orderId': orderId});
      final res = await http.get(uri, headers: {'Accept': 'application/json'});

      if (res.statusCode < 200 || res.statusCode > 299) {
        return PaymentResult(
          success: false,
          message: 'status failed: ${res.statusCode}',
          data: {'body': res.body},
        );
      }
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final paid = json['paid'] == true;
      final status = (json['orderStatus'] ?? '').toString();
      final error = json['errorMessage']?.toString();
      return PaymentResult(
        success: paid,
        message:
            paid ? 'Оплата успешна' : (error ?? 'Оплата не завершена: $status'),
        data: json,
      );
    } catch (e, st) {
      log('fetchStatus error: $e\n$st');
      return PaymentResult(success: false, message: e.toString());
    }
  }
}
