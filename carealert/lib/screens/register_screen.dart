import 'package:flutter/material.dart';

import '../services/app_services.dart';
import '../theme/carealert_theme.dart';
import '../utils/validators.dart';
import '../widgets/unsaved_changes.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onLoggedIn});

  final VoidCallback onLoggedIn;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _role = 'vet';
  String? _error;
  bool _busy = false;
  bool _allowPop = false;

  bool get _dirty =>
      _fullName.text.trim().isNotEmpty ||
      _username.text.trim().isNotEmpty ||
      _password.text.isNotEmpty ||
      _confirm.text.isNotEmpty ||
      _role != 'vet';

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final result = await AppServices.auth.register(
      username: _username.text,
      password: _password.text,
      fullName: _fullName.text,
      role: _role,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.ok) {
      setState(() => _error = result.message);
      return;
    }
    _allowPop = true;
    widget.onLoggedIn();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _onPop(bool didPop) async {
    if (didPop) return;
    if (!_dirty) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final leave = await confirmDiscardChanges(context);
    if (leave && mounted) {
      setState(() => _allowPop = true);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(title: const Text('Register staff')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextFormField(
                          key: const Key('register_fullname'),
                          controller: _fullName,
                          maxLength: Validators.maxFullName,
                          decoration: const InputDecoration(labelText: 'Full name'),
                          validator: Validators.fullName,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('register_username'),
                          controller: _username,
                          maxLength: Validators.maxUsername,
                          decoration: const InputDecoration(labelText: 'Username'),
                          validator: Validators.username,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('register_password'),
                          controller: _password,
                          maxLength: Validators.maxPassword,
                          decoration: const InputDecoration(labelText: 'Password'),
                          obscureText: true,
                          validator: Validators.newPassword,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('register_confirm'),
                          controller: _confirm,
                          maxLength: Validators.maxPassword,
                          decoration: const InputDecoration(labelText: 'Confirm password'),
                          obscureText: true,
                          validator: (value) =>
                              Validators.confirmPassword(value, _password.text),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: const Key('register_role'),
                          initialValue: _role,
                          decoration: const InputDecoration(labelText: 'Role'),
                          items: const [
                            DropdownMenuItem(value: 'vet', child: Text('Veterinarian')),
                            DropdownMenuItem(value: 'nurse', child: Text('Nurse')),
                          ],
                          onChanged: (value) => setState(() => _role = value ?? 'vet'),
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
                            key: const Key('register_button'),
                            onPressed: _busy ? null : _submit,
                            child: Text(_busy ? 'Please wait...' : 'Register'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
