import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'audio/playback_controller.dart';
import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'data/library_repository.dart';
import 'features/home_shell.dart';

class MsMp3App extends StatelessWidget {
  const MsMp3App({
    super.key,
    required this.repository,
    required this.controller,
  });

  final LibraryRepository repository;
  final PlaybackController controller;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LibraryRepository>.value(value: repository),
        ChangeNotifierProvider<PlaybackController>.value(value: controller),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const HomeShell(),
      ),
    );
  }
}
