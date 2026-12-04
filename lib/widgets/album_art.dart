import 'dart:io';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/utils.dart';

class AlbumArt extends StatelessWidget {
  const AlbumArt({
    super.key,
    this.title = '',
    this.artworkPath,
    this.size = 48,
    this.borderRadius = 12,
  });

  final String title;
  final String? artworkPath;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final path = artworkPath;
    if (path != null && path.isNotEmpty) {
      final uri = Uri.tryParse(path);
      if (uri != null && uri.scheme == 'file') {
        return Image.file(
          File(uri.toFilePath()),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
      if (path.startsWith('http')) {
        return Image.network(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
        );
      }
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.accentGradient),
      child: Center(
        child: Text(
          initials(title.isEmpty ? '?' : title),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: size * 0.32,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}
