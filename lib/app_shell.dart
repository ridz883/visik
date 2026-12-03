import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/player_screen.dart';
import 'screens/search_screen.dart';
import 'services/api_service.dart';
import 'services/audio_handler.dart';
import 'services/library_service.dart';
import 'services/sleep_timer_service.dart';
import 'widgets/mini_player.dart';

/// App shell: 3 tab (Home / Search / Library) + MiniPlayer di atas
/// BottomNavigationBar. Tap MiniPlayer membuka PlayerScreen fullscreen.
class AppShell extends StatefulWidget {
  const AppShell({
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
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _openPlayer() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => PlayerScreen(
          audio: widget.audio,
          api: widget.api,
          library: widget.library,
          sleepTimer: widget.sleepTimer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                HomeScreen(
                  api: widget.api,
                  audio: widget.audio,
                  library: widget.library,
                ),
                SearchScreen(
                  api: widget.api,
                  audio: widget.audio,
                  library: widget.library,
                ),
                LibraryScreen(
                  library: widget.library,
                  audio: widget.audio,
                ),
              ],
            ),
          ),
          MiniPlayer(audio: widget.audio, onTap: _openPlayer),
          BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.search),
                label: 'Search',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.library_music),
                label: 'Library',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
