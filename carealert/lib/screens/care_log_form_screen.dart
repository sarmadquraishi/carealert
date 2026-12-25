import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../utils/validators.dart';
import '../widgets/unsaved_changes.dart';

class CareLogFormScreen extends StatefulWidget {
  const CareLogFormScreen({
    super.key,
    required this.animalId,
    required this.staffId,
    this.log,
  });

  final String animalId;
  final String staffId;
  final CareLog? log;

  @override
  State<CareLogFormScreen> createState() => _CareLogFormScreenState();
}

class _CareLogFormScreenState extends State<CareLogFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _details;
  late final TextEditingController _temperature;
  String _type = 'medication';
  bool _saving = false;
  bool _allowPop = false;

  bool get _isEdit => widget.log != null;

  bool get _dirty {
    final log = widget.log;
    if (log == null) {
      return _details.text.trim().isNotEmpty ||
          _temperature.text.trim().isNotEmpty ||
          _type != 'medication';
    }
    return _details.text.trim() != log.details ||
        _temperature.text.trim() != (log.temperatureC?.toString() ?? '') ||
        _type != log.logType;
  }

  @override
  void initState() {
    super.initState();
    _details = TextEditingController(text: widget.log?.details ?? '');
    _temperature = TextEditingController(
      text: widget.log?.temperatureC?.toString() ?? '',
    );
    _type = widget.log?.logType ?? 'medication';
  }

  @override
  void dispose() {
    _details.dispose();
    _temperature.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final now = AppServices.db.nowIso();
      final temp = _temperature.text.trim().isEmpty
          ? null
          : double.parse(_temperature.text.trim());
      if (_isEdit) {
        final old = widget.log!;
        await AppServices.db.updateCareLog(
          CareLog(
            id: old.id,
            animalId: old.animalId,
            staffId: old.staffId,
            logType: _type,
            details: _details.text.trim(),
            temperatureC: temp,
            recordedAt: old.recordedAt,
            updatedAt: now,
            version: old.version + 1,
          ),
        );
      } else {
        await AppServices.db.insertCareLog(
          CareLog(
            id: const Uuid().v4(),
            animalId: widget.animalId,
            staffId: widget.staffId,
            logType: _type,
            details: _details.text.trim(),
            temperatureC: temp,
            recordedAt: now,
            updatedAt: now,
          ),
        );
      }
      _allowPop = true;
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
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
        appBar: AppBar(title: Text(_isEdit ? 'Edit care log' : 'Add care log')),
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
                        DropdownButtonFormField<String>(
                          key: const Key('log_type'),
                          initialValue: _type,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: const [
                            DropdownMenuItem(value: 'medication', child: Text('Medication')),
                            DropdownMenuItem(
                              value: 'vaccination',
                              child: Text('Vaccination'),
                            ),
                            DropdownMenuItem(
                              value: 'temperature',
                              child: Text('Temperature'),
                            ),
                            DropdownMenuItem(value: 'recovery', child: Text('Recovery')),
                          ],
                          onChanged: (value) => setState(() => _type = value ?? 'medication'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('log_details'),
                          controller: _details,
                          maxLength: Validators.maxDetails,
                          decoration: const InputDecoration(labelText: 'Details'),
                          validator: Validators.careDetails,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('log_temperature'),
                          controller: _temperature,
                          decoration: const InputDecoration(
                            labelText: 'Temperature C (required for temperature checks)',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (value) => Validators.temperature(
                            value,
                            required: _type == 'temperature',
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            key: const Key('log_save'),
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Saving...' : 'Save log'),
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
