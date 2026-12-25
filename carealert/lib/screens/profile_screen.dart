import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../theme/carealert_theme.dart';
import '../theme/theme_controller.dart';
import 'conflicts_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.staff,
    required this.onLogout,
    this.active = true,
  });

  final Staff staff;
  final VoidCallback onLogout;
  final bool active;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _online = true;
  int _pending = 0;
  final _tempMin = TextEditingController();
  final _tempMax = TextEditingController();
  String? _rangeError;
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _load();
    }
  }

  @override
  void dispose() {
    _tempMin.dispose();
    _tempMax.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final online = await AppServices.sync.hasInternet();
    final pending = await AppServices.db.pendingSyncItems();
    final tempMin = await AppServices.settings.tempMin();
    final tempMax = await AppServices.settings.tempMax();
    final darkMode = await AppServices.settings.darkModeEnabled();
    if (!mounted) return;
    setState(() {
      _online = online;
      _pending = pending.length;
      _tempMin.text = tempMin.toString();
      _tempMax.text = tempMax.toString();
      _darkMode = darkMode;
    });
  }

  Future<void> _saveRange() async {
    final min = double.tryParse(_tempMin.text.trim());
    final max = double.tryParse(_tempMax.text.trim());
    if (min == null || max == null || min >= max) {
      setState(() => _rangeError = 'Enter a minimum below the maximum.');
      return;
    }
    await AppServices.settings.saveTempRange(min: min, max: max);
    if (!mounted) return;
    setState(() => _rangeError = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Normal temperature range saved')),
    );
  }

  Future<void> _logout() async {
    await AppServices.notifications.removeTokenOnLogout(widget.staff.id);
    await AppServices.auth.logout();
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: CareAlertColors.teal,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.staff.fullName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text('Role: ${widget.staff.role}'),
                        Text('Username: ${widget.staff.username}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(
                _online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
              ),
              title: Text(_online ? 'Online' : 'Offline'),
              subtitle: Text(
                _pending == 0
                    ? 'No local changes waiting to sync'
                    : '$_pending change(s) waiting to sync',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              key: const Key('dark_mode_switch'),
              title: const Text('Dark mode'),
              subtitle: const Text('Use the dark clinic theme on this phone'),
              value: _darkMode,
              onChanged: (value) async {
                await ThemeController.setDark(
                  value,
                  AppServices.settings.setDarkMode,
                );
                if (!mounted) return;
                setState(() => _darkMode = value);
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Normal temperature range',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text('Readings outside this range show a warning on the chart.'),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('temp_min'),
                    controller: _tempMin,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minimum C'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('temp_max'),
                    controller: _tempMax,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Maximum C'),
                  ),
                  if (_rangeError != null) ...[
                    const SizedBox(height: 8),
                    Text(_rangeError!, style: const TextStyle(color: CareAlertColors.emergency)),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      key: const Key('save_temp_range'),
                      onPressed: _saveRange,
                      child: const Text('Save range'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              key: const Key('conflicts_button'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ConflictsScreen()),
                );
              },
              icon: const Icon(Icons.rule_folder_outlined),
              label: const Text('Review sync conflicts'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              key: const Key('logout_button'),
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ),
        ],
      ),
    );
  }
}
