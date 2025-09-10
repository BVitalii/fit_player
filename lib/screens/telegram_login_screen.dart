import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/config.dart';
import '../services/auth_service.dart';

class TelegramLoginScreen extends StatefulWidget {
  const TelegramLoginScreen({super.key});

  @override
  State<TelegramLoginScreen> createState() => _TelegramLoginScreenState();
}

class _TelegramLoginScreenState extends State<TelegramLoginScreen> {
  late final WebViewController _controller;
  String? _status;

  @override
  void initState() {
    super.initState();
    _controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageStarted: (url) {
                if (url.startsWith(AppConfig.telegramReturnUrl)) {
                  _handleReturned(url);
                }
              },
            ),
          );
    _openStart();
  }

  Future<void> _openStart() async {
    setState(() {
      _status = 'Открываю Telegram авторизацию...';
    });
    final startUrl = Uri.parse(
      '${AppConfig.backendBaseUrl}/auth/telegram/start',
    ).replace(queryParameters: {'returnUrl': AppConfig.telegramReturnUrl});
    await _controller.loadRequest(startUrl);
    setState(() {
      _status = null;
    });
  }

  Future<void> _handleReturned(String url) async {
    final uri = Uri.parse(url);
    final token = uri.queryParameters['token'];
    final userId = uri.queryParameters['userId'];
    if (token != null && userId != null) {
      AuthService.shared.setSession(token: token, userId: userId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _status = 'Не удалось получить токен с сервера';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Вход через Telegram')),
      body: Column(
        children: [
          if (_status != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(_status!)),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
