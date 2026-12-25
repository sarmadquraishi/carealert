import 'package:flutter/material.dart';

import '../theme/carealert_theme.dart';
import '../utils/animal_status.dart';

class SpeciesAvatar extends StatelessWidget {
  const SpeciesAvatar({super.key, required this.species, this.radius = 24});

  final String species;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final lower = species.toLowerCase();
    final icon = lower.contains('cat')
        ? Icons.cruelty_free
        : lower.contains('bird')
            ? Icons.flutter_dash
            : lower.contains('dog')
                ? Icons.pets
                : Icons.pets_outlined;
    return CircleAvatar(
      radius: radius,
      backgroundColor: CareAlertColors.teal.withValues(alpha: 0.14),
      child: Icon(icon, color: CareAlertColors.teal),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = displayAnimalStatus(status);
    final color = switch (status) {
      'critical' => CareAlertColors.emergency,
      'recovering' => CareAlertColors.due,
      _ => CareAlertColors.stable,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class LoadingCards extends StatelessWidget {
  const LoadingCards({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (index) {
        return Container(
          height: 84,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
        );
      }),
    );
  }
}
