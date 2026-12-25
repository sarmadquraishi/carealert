import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../services/app_services.dart';
import '../utils/validators.dart';
import '../widgets/unsaved_changes.dart';

class AnimalFormScreen extends StatefulWidget {
  const AnimalFormScreen({super.key, this.animal});

  final Animal? animal;

  @override
  State<AnimalFormScreen> createState() => _AnimalFormScreenState();
}

class _AnimalFormScreenState extends State<AnimalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _species;
  late final TextEditingController _breed;
  late final TextEditingController _enclosure;
  late final TextEditingController _notes;
  String _status = 'healthy';
  bool _saving = false;
  bool _allowPop = false;

  bool get _isEdit => widget.animal != null;

  bool get _dirty {
    final animal = widget.animal;
    if (animal == null) {
      return _name.text.trim().isNotEmpty ||
          _species.text.trim().isNotEmpty ||
          _breed.text.trim().isNotEmpty ||
          _enclosure.text.trim().isNotEmpty ||
          _notes.text.trim().isNotEmpty ||
          _status != 'healthy';
    }
    return _name.text.trim() != animal.name ||
        _species.text.trim() != animal.species ||
        _breed.text.trim() != animal.breed ||
        _enclosure.text.trim() != animal.enclosure ||
        _notes.text.trim() != animal.notes ||
        _status != animal.status;
  }

  @override
  void initState() {
    super.initState();
    final animal = widget.animal;
    _name = TextEditingController(text: animal?.name ?? '');
    _species = TextEditingController(text: animal?.species ?? '');
    _breed = TextEditingController(text: animal?.breed ?? '');
    _enclosure = TextEditingController(text: animal?.enclosure ?? '');
    _notes = TextEditingController(text: animal?.notes ?? '');
    _status = animal?.status ?? 'healthy';
  }

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _breed.dispose();
    _enclosure.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final now = AppServices.db.nowIso();
      if (_isEdit) {
        final updated = widget.animal!.copyWith(
          name: _name.text.trim(),
          species: _species.text.trim(),
          breed: _breed.text.trim(),
          enclosure: _enclosure.text.trim(),
          status: _status,
          notes: _notes.text.trim(),
          updatedAt: now,
          version: widget.animal!.version + 1,
        );
        await AppServices.db.updateAnimal(updated);
      } else {
        await AppServices.db.insertAnimal(
          Animal(
            id: const Uuid().v4(),
            name: _name.text.trim(),
            species: _species.text.trim(),
            breed: _breed.text.trim(),
            enclosure: _enclosure.text.trim(),
            status: _status,
            notes: _notes.text.trim(),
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
        appBar: AppBar(title: Text(_isEdit ? 'Edit animal' : 'Add animal')),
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
                          key: const Key('animal_name'),
                          controller: _name,
                          maxLength: Validators.maxAnimalName,
                          decoration: const InputDecoration(labelText: 'Name', counterText: ''),
                          validator: Validators.animalName,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('animal_species'),
                          controller: _species,
                          maxLength: Validators.maxSpecies,
                          decoration: const InputDecoration(labelText: 'Species', counterText: ''),
                          validator: Validators.species,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('animal_breed'),
                          controller: _breed,
                          maxLength: Validators.maxBreed,
                          decoration: const InputDecoration(labelText: 'Breed', counterText: ''),
                          validator: Validators.breed,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('animal_enclosure'),
                          controller: _enclosure,
                          maxLength: Validators.maxEnclosure,
                          decoration: const InputDecoration(labelText: 'Enclosure', counterText: ''),
                          validator: Validators.enclosure,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: const Key('animal_status'),
                          initialValue: _status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'healthy', child: Text('Stable')),
                            DropdownMenuItem(value: 'recovering', child: Text('Recovering')),
                            DropdownMenuItem(value: 'critical', child: Text('Critical')),
                          ],
                          onChanged: (value) => setState(() => _status = value ?? 'healthy'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('animal_notes'),
                          controller: _notes,
                          maxLength: Validators.maxNotes,
                          decoration: const InputDecoration(labelText: 'Notes', counterText: ''),
                          maxLines: 3,
                          validator: Validators.notes,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            key: const Key('animal_save'),
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Saving...' : 'Save'),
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
