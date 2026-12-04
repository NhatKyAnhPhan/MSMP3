import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_config.dart';
import '../core/app_theme.dart';
import '../data/library_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _baseController;
  late final TextEditingController _tokenController;

  @override
  void initState() {
    super.initState();
    final repo = context.read<LibraryRepository>();
    _baseController = TextEditingController(text: repo.apiBaseUrl);
    _tokenController = TextEditingController(text: repo.apiToken);
  }

  @override
  void dispose() {
    _baseController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<LibraryRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 140),
          children: [
            _sectionTitle('Kết nối backend'),
            const SizedBox(height: 8),
            const Text(
              'Dùng cho tính năng dán link. Chạy server trong thư mục server/ '
              'rồi điền địa chỉ IP của máy chạy server.',
              style: TextStyle(fontSize: 13, color: kTextMuted, height: 1.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _baseController,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ API',
                hintText: 'http://127.0.0.1:8000',
                prefixIcon: Icon(Icons.dns_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tokenController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'API token (tuỳ chọn)',
                hintText: 'Để trống nếu server không đặt token',
                prefixIcon: Icon(Icons.key_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () async {
                await repo.setApiBaseUrl(_baseController.text);
                await repo.setApiToken(_tokenController.text);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã lưu cài đặt')),
                );
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Lưu'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _presetChip('Windows', 'http://127.0.0.1:8000'),
                _presetChip('Android emulator', 'http://10.0.2.2:8000'),
              ],
            ),
            const SizedBox(height: 28),
            _sectionTitle('Thông tin app'),
            const SizedBox(height: 8),
            _infoTile(Icons.tune_rounded, 'Chế độ build', AppConfig.modeLabel),
            _infoTile(Icons.library_music_rounded, 'Bài trong kho',
                '${repo.tracks.length}'),
            _infoTile(Icons.folder_outlined, 'Thư mục nhạc',
                repo.musicDir.path),
            const SizedBox(height: 24),
            const Text(
              'Bản Store dùng nguồn nhạc hợp pháp. Tính năng tải từ YouTube, '
              'TikTok, Facebook, Instagram chỉ bật ở bản Cá nhân.',
              style: TextStyle(fontSize: 12, color: kTextMuted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      );

  Widget _presetChip(String label, String url) => ActionChip(
        label: Text(label),
        onPressed: () => _baseController.text = url,
      );

  Widget _infoTile(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 18, color: kAccent),
            const SizedBox(width: 12),
            SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 12, color: kTextMuted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}
