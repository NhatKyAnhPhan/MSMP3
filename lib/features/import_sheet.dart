import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../core/app_config.dart';
import '../core/app_theme.dart';
import '../data/library_repository.dart';
import 'link_import_screen.dart';

const Set<String> _audioExtensions = {
  '.mp3', '.m4a', '.aac', '.flac', '.ogg', '.opus', '.wav', '.wma',
};

Future<void> showImportSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Text(
              'Thêm nhạc vào kho',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            _ImportOption(
              icon: Icons.audiotrack_rounded,
              title: 'Chọn file nhạc',
              subtitle: 'Nhiều file cùng lúc',
              onTap: () => _pickFiles(sheetContext),
            ),
            if (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
              _ImportOption(
                icon: Icons.folder_open_rounded,
                title: 'Chọn cả thư mục',
                subtitle: 'Quét và thêm mọi file nhạc bên trong',
                onTap: () => _pickFolder(sheetContext),
              ),
            if (AppConfig.allowLinkImport)
              _ImportOption(
                icon: Icons.link_rounded,
                title: 'Dán link mạng xã hội',
                subtitle: 'YouTube, TikTok, Facebook, Instagram',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LinkImportScreen(),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: kSurfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: kAccent),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

Future<void> _pickFiles(BuildContext context) async {
  final navigator = Navigator.of(context);
  final repo = context.read<LibraryRepository>();
  try {
    final picked = await FilePicker.pickFiles(type: FileType.audio);
    if (!context.mounted) return;
    final paths = picked.map((f) => f.path).whereType<String>().toList();
    if (paths.isEmpty) return;

    var imported = 0;
    for (final path in paths) {
      await repo.importLocalFile(path);
      imported++;
    }
    navigator.pop();
    if (!context.mounted) return;
    _toast(context, 'Đã thêm $imported bài vào kho');
  } catch (e) {
    if (!context.mounted) return;
    navigator.pop();
    _toast(context, 'Lỗi: $e');
  }
}

Future<void> _pickFolder(BuildContext context) async {
  final navigator = Navigator.of(context);
  final repo = context.read<LibraryRepository>();
  try {
    final folderUri = await FilePicker.pickDirectory();
    if (!context.mounted) return;
    if (folderUri == null) return;

    final files = Directory(folderUri.toFilePath())
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => _audioExtensions.contains(
              p.extension(f.path).toLowerCase(),
            ))
        .toList();

    if (files.isEmpty) {
      navigator.pop();
      _toast(context, 'Thư mục này không có file nhạc');
      return;
    }

    var imported = 0;
    for (final file in files) {
      await repo.importLocalFile(file.path);
      imported++;
    }
    navigator.pop();
    if (!context.mounted) return;
    _toast(context, 'Đã thêm $imported bài từ thư mục');
  } catch (e) {
    if (!context.mounted) return;
    navigator.pop();
    _toast(context, 'Lỗi: $e');
  }
}

void _toast(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
