/// Turns stored UTC timestamps into local clinic time.
String formatLocalDateTime(String? iso) {
  if (iso == null || iso.trim().isEmpty) return 'Unknown time';
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final local = parsed.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hour:$minute';
}
