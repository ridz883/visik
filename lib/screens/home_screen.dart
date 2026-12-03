import 'package:flutter/material.dart';

import '../models/home_data.dart';
import '../models/track.dart';
import '../services/api_service.dart';
import '../services/audio_handler.dart';
import '../services/library_service.dart';
import '../theme.dart';
import '../widgets/shelf_section.dart';

/// Beranda: sapaan sesuai jam, Quick Picks, lalu tiap Shelf.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.audio,
    required this.library,
  });

  final ApiService api;
  final VosikAudioHandler audio;
  final LibraryService library;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<HomeData> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = widget.api.getHome();
  }

  Future<void> _refresh() async {
    final future = widget.api.getHome();
    setState(() => _homeFuture = future);
    await future;
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _playTrack(Track track, List<Track> queue) async {
    await widget.audio.playTrack(track, queue: queue);
    await widget.library.addToHistory(track);
  }

  List<Track> _fullQueue(HomeData data) {
    final queue = <Track>[...data.quickPicks];
    for (final shelf in data.shelves) {
      queue.addAll(shelf.items);
    }
    return queue;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_greeting())),
      body: FutureBuilder<HomeData>(
        future: _homeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      color: VosikTheme.kTextSecondary,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat beranda',
                      style: TextStyle(
                        color: VosikTheme.kTextPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: VosikTheme.kTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refresh,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data;
          if (data == null) {
            return const Center(
              child: Text(
                'Belum ada musik untuk ditampilkan.',
                style: TextStyle(color: VosikTheme.kTextSecondary),
              ),
            );
          }

          final queue = _fullQueue(data);

          return RefreshIndicator(
            onRefresh: _refresh,
            color: VosikTheme.kAccent,
            child: ListView(
              children: [
                if (data.quickPicks.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Text(
                      'Quick Picks',
                      style: TextStyle(
                        color: VosikTheme.kTextPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 3.4,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: data.quickPicks.length,
                    itemBuilder: (context, index) {
                      final track = data.quickPicks[index];
                      return _QuickPickCard(
                        track: track,
                        onTap: () => _playTrack(track, queue),
                      );
                    },
                  ),
                ],
                for (final shelf in data.shelves)
                  ShelfSection(
                    title: shelf.title,
                    tracks: shelf.items,
                    onTap: (track) => _playTrack(track, queue),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuickPickCard extends StatelessWidget {
  const _QuickPickCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: VosikTheme.kCard,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(8),
              ),
              child: SizedBox(
                width: 56,
                height: double.infinity,
                child: track.thumbnail.isEmpty
                    ? Container(
                        color: VosikTheme.kSurface,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.music_note,
                          color: VosikTheme.kTextSecondary,
                        ),
                      )
                    : Image.network(
                        track.thumbnail,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                              color: VosikTheme.kSurface,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.music_note,
                                color: VosikTheme.kTextSecondary,
                              ),
                            ),
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: VosikTheme.kTextPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
