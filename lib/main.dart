import 'package:flutter/material.dart';

import 'app.dart';
import 'audio/audio_handler.dart';
import 'audio/playback_controller.dart';
import 'data/library_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = LibraryRepository();
  await repository.init();

  final handler = await initAudioHandler(repository);
  final controller = PlaybackController(handler);

  runApp(MsMp3App(repository: repository, controller: controller));
}
