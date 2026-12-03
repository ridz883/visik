import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/track.dart';
import '../services/audio_handler.dart';
import '../theme.dart';

/// Mini player di atas bottom navigation.
/// Hanya tampil saat ada lagu yang sedang diputar/dijeda.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.audio, required this.onTap});

  final VosikAudioHandler audio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Track?>(
      stream: audio.currentTrackStream,
      builder: (context, snapshot) {
        final track = snapshot.data;
        if (track == null) return const SizedBox.shrink();

        return GestureDetector(
          onTap: onTap,
          child: Container(
            color: VosikTheme.kCard,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: track.thumbnail.isEmpty
                              ? Container(
                                  color: VosikTheme.kSurface,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.music_note,
                                    color: VosikTheme.kTextSecondary,
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: track.thumbnail,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: VosikTheme.kSurface,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.music_note,
                                      color: VosikTheme.kTextSecondary,
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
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
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: VosikTheme.kTextPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: VosikTheme.kTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StreamBuilder<bool>(
                      stream: audio.playingStream,
                      initialData: false,
                      builder: (context, playingSnapshot) {
                        final playing = playingSnapshot.data ?? false;
                        return IconButton(
                          icon: Icon(
                            playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled,
                            color: VosikTheme.kTextPrimary,
                            size: 36,
                          ),
                          onPressed: () {
                            if (playing) {
                              audio.pause();
                            } else {
                              audio.play();
                            }
                          },
                        );
                      },
                    ),
                  ],
                ),
                _ProgressBar(audio: audio),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.audio});

  final VosikAudioHandler audio;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: audio.positionStream,
      initialData: Duration.zero,
      builder: (context, positionSnapshot) {
        return StreamBuilder<Duration?>(
          stream: audio.durationStream,
          builder: (context, durationSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final duration = durationSnapshot.data ?? Duration.zero;
            final progress = duration.inMilliseconds > 0
                ? (position.inMilliseconds / duration.inMilliseconds).clamp(
                    0.0,
                    1.0,
                  )
                : 0.0;
            return LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(
                VosikTheme.kAccent,
              ),
              minHeight: 2,
            );
          },
        );
      },
    );
  }
}
