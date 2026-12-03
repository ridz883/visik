import 'package:flutter/material.dart';

import '../models/track.dart';
import '../services/audio_handler.dart';
import '../services/library_service.dart';
import '../theme.dart';
import '../widgets/track_tile.dart';

/// Library: lagu yang disukai + riwayat putar.
/// Mendengarkan [LibraryService] (ChangeNotifier) via ListenableBuilder.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.library,
    required this.audio,
  });

  final LibraryService library;
  final VosikAudioHandler audio;

  Future<void> _playTrack(Track track) async {
    await audio.playTrack(track);
    await library.addToHistory(track);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your Library')),
      body: ListenableBuilder(
        listenable: library,
        builder: (context, child) {
          final liked = library.likedTracks;
          final history = library.history;

          return ListView(
            children: [
              _SectionHeader(
                title: 'Liked Songs',
                count: liked.length,
              ),
              if (liked.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Belum ada lagu yang disukai. Ketuk ikon hati di lagu mana pun.',
                    style: TextStyle(color: VosikTheme.kTextSecondary),
                  ),
                )
              else
                for (final track in liked)
                  TrackTile(
                    track: track,
                    onTap: () => _playTrack(track),
                    trailing: _LikeButton(
                      liked: true,
                      onPressed: () => library.toggleLike(track),
                    ),
                  ),
              _SectionHeader(
                title: 'Recently Played',
                count: history.length,
              ),
              if (history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Belum ada riwayat putar.',
                    style: TextStyle(color: VosikTheme.kTextSecondary),
                  ),
                )
              else
                for (final track in history)
                  TrackTile(
                    track: track,
                    onTap: () => _playTrack(track),
                    trailing: _LikeButton(
                      liked: library.isLiked(track.videoId),
                      onPressed: () => library.toggleLike(track),
                    ),
                  ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: VosikTheme.kTextPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '($count)',
            style: const TextStyle(
              color: VosikTheme.kTextSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.liked, required this.onPressed});

  final bool liked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        liked ? Icons.favorite : Icons.favorite_border,
        color: liked ? VosikTheme.kAccent : VosikTheme.kTextSecondary,
      ),
      onPressed: onPressed,
    );
  }
}
