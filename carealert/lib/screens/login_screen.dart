import 'package:flutter/material.dart';

import '../services/app_services.dart';
import '../theme/carealert_theme.dart';
import '../utils/validators.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLoggedIn});

  final VoidCallback onLoggedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final result = await AppServices.auth.login(
      username: _username.text,
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.ok) {
      setState(() => _error = result.message);
      return;
    }
    widget.onLoggedIn();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 24),
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: CareAlertColors.teal,
                  child: Icon(Icons.health_and_safety, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 16),
                Text(
                  'CareAlert login',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Staff can log in offline. The password is checked against a salted hash.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextFormField(
                          key: const Key('login_username'),
                          controller: _username,
                          maxLength: Validators.maxUsername,
                          decoration: const InputDecoration(labelText: 'Username'),
                          validator: Validators.username,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('login_password'),
                          controller: _password,
                          maxLength: Validators.maxPassword,
                          decoration: const InputDecoration(labelText: 'Password'),
                          obscureText: true,
                          validator: Validators.password,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(_error!, style: const TextStyle(color: CareAlertColors.emergency)),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            key: const Key('login_button'),
                            onPressed: _busy ? null : _submit,
                            child: Text(_busy ? 'Please wait...' : 'Log in'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('go_register'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegisterScreen(onLoggedIn: widget.onLoggedIn),
                      ),
                    );
                  },
                  child: const Text('Create a staff account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
