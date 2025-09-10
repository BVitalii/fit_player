import 'package:flutter/material.dart';
import 'main_tab_screen.dart';
import '../services/auth_service.dart';

import 'telegram_login_screen.dart';
import '../services/firebase_auth_service.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignedIn = false;
  bool _loading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) {
      return const MainTabScreen();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 100),

          const Text(
            "Добро пожаловать.",
            style: TextStyle(fontSize: 35, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 50),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
              enableSuggestions: false,
              autocorrect: false,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              decoration: InputDecoration(
                hintText: "Email",
                filled: true,
                fillColor: Colors.grey.shade200,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _passwordController,
              obscureText: true,
              keyboardType: TextInputType.visiblePassword,
              textCapitalization: TextCapitalization.none,
              enableSuggestions: false,
              autocorrect: false,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                hintText: "Пароль",
                filled: true,
                fillColor: Colors.grey.shade200,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _loading ? null : _onFirebaseEmailSignIn,
                child: Text(
                  _loading ? 'Подождите...' : 'Войти',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.telegram),
                onPressed:
                    _loading
                        ? null
                        : () async {
                          final ok = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TelegramLoginScreen(),
                            ),
                          );
                          if (!mounted) return;
                          if (ok == true && AuthService.shared.userId != null) {
                            setState(() {
                              _isSignedIn = true;
                            });
                          }
                        },
                label: const Text('Войти через Telegram'),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: TextButton(
                onPressed:
                    _loading
                        ? null
                        : () async {
                          setState(() {
                            _loading = true;
                            _error = null;
                          });
                          try {
                            await FirebaseAuthService.shared.signUpWithEmail(
                              email: _emailController.text.trim(),
                              password: _passwordController.text,
                            );
                            if (!mounted) return;
                            setState(() {
                              _isSignedIn = true;
                              _loading = false;
                            });
                          } catch (e) {
                            setState(() {
                              _error = e.toString();
                              _loading = false;
                            });
                          }
                        },
                child: const Text(
                  "Зарегистрироваться",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ),
          ),

          const Spacer(),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Future<void> _onFirebaseEmailSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await FirebaseAuthService.shared.signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() {
        _isSignedIn = true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }
}
