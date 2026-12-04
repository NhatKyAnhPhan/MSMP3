String formatDuration(Duration duration) {
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

String sanitizeFileName(String name) {
  final cleaned = name
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return 'track';
  return cleaned;
}

String initials(String text) {
  final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.take(2).map((w) => w[0].toUpperCase()).join();
}

String artistFromFileName(String fileName) {
  final base = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
  final parts = base.split(' - ');
  if (parts.length >= 2) return parts.first.trim();
  return 'Nghệ sĩ chưa rõ';
}

String titleFromFileName(String fileName) {
  final base = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
  final parts = base.split(' - ');
  return (parts.length >= 2 ? parts.sublist(1).join(' - ') : base).trim();
}
