import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../utils/local_time.dart';
import '../widgets/clinic_widgets.dart';

class ConflictsScreen extends StatefulWidget {
  const ConflictsScreen({super.key});

  @override
  State<ConflictsScreen> createState() => _ConflictsScreenState();
}

class _ConflictsScreenState extends State<ConflictsScreen> {
  List<ConflictRecord> _conflicts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppServices.db.getConflicts();
    if (!mounted) return;
    setState(() {
      _conflicts = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sync conflicts')),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: LoadingCards(),
            )
          : _conflicts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyState(
                    icon: Icons.verified_outlined,
                    title: 'No conflicts',
                    message: 'Local and server copies currently agree.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _conflicts.length,
                  itemBuilder: (context, index) {
                    final conflict = _conflicts[index];
                    final local = jsonDecode(conflict.localPayload);
                    final server = jsonDecode(conflict.serverPayload);
                    final localName = local is Map ? (local['name'] ?? local['details'] ?? conflict.entityType) : conflict.entityType;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$localName',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Saved ${formatLocalDateTime(conflict.createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text('This phone: $local'),
                            Text('Server: $server'),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    await AppServices.sync.keepLocal(conflict);
                                    await _load();
                                  },
                                  child: const Text('Keep mine'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await AppServices.sync.keepServer(conflict);
                                    await _load();
                                  },
                                  child: const Text('Keep server'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
