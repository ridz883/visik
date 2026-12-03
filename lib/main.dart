import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'services/api_service.dart';
import 'services/audio_handler.dart';
import 'services/library_service.dart';
import 'services/sleep_timer_service.dart';
import 'services/stream_service.dart';
import 'theme.dart';

/// Entry point Vosik.
///
/// Menginisialisasi audio service (foreground service Android untuk
/// background playback) SEBELUM runApp, lalu membangun service lain
/// (API, library, sleep timer) dan melemparkannya ke [AppShell].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final api = ApiService();
  final streams = StreamService();
  final audio = await AudioService.init(
    builder: () => VosikAudioHandler(
      apiService: api,
      streamService: streams,
    ),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.vosik.app.audio',
      androidNotificationChannelName: 'Vosik Playback',
      androidNotificationOngoing: true,
    ),
  );
  final library = LibraryService();
  await library.init();
  final sleepTimer = SleepTimerService();

  runApp(
    VosikApp(
      api: api,
      audio: audio,
      library: library,
      sleepTimer: sleepTimer,
    ),
  );
}

class VosikApp extends StatelessWidget {
  const VosikApp({
    super.key,
    required this.api,
    required this.audio,
    required this.library,
    required this.sleepTimer,
  });

  final ApiService api;
  final VosikAudioHandler audio;
  final LibraryService library;
  final SleepTimerService sleepTimer;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vosik',
      debugShowCheckedModeBanner: false,
      theme: VosikTheme.dark,
      home: AppShell(
        api: api,
        audio: audio,
        library: library,
        sleepTimer: sleepTimer,
      ),
    );
  }
}
