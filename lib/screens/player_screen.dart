import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/lyrics.dart';
import '../models/track.dart';
import '../services/api_service.dart';
import '../services/audio_handler.dart';
import '../services/library_service.dart';
import '../services/sleep_timer_service.dart';
import '../theme.dart';
import '../widgets/track_tile.dart';

/// Full player: artwork besar, kontrol, lirik tersinkron, Up Next,
/// dan sleep timer.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.audio,
    required this.api,
    required this.library,
    required this.sleepTimer,
  });

  final VosikAudioHandler audio;
  final ApiService api;
  final LibraryService library;
  final SleepTimerService sleepTimer;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final ScrollController _lyricsScrollController = ScrollController();
  int _lastActiveLyricIndex = -1;

  @override
  void dispose() {
    _lyricsScrollController.dispose();
    super.dispose();
  }

  /// Baris aktif: startMs <= position < startMs baris berikutnya.
  int _activeLyricIndex(Lyrics lyrics, Duration position) {
    final posMs = position.inMilliseconds;
    var active = -1;
    for (var i = 0; i < lyrics.lines.length; i++) {
      if (lyrics.lines[i].startMs <= posMs) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }

  void _maybeScrollToLyric(int activeIndex) {
    if (activeIndex < 0 || activeIndex == _lastActiveLyricIndex) return;
    _lastActiveLyricIndex = activeIndex;
    if (!_lyricsScrollController.hasClients) return;
    // Perkiraan tinggi tiap baris lirik (padding + teks 2 baris).
    const itemHeight = 56.0;
    final offset = (activeIndex * itemHeight - 120).clamp(
      0.0,
      _lyricsScrollController.position.maxScrollExtent,
    );
    _lyricsScrollController.animateTo(
      offset,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  IconData _repeatIcon(LoopMode mode) {
    switch (mode) {
      case LoopMode.off:
        return Icons.repeat;
      case LoopMode.all:
        return Icons.repeat;
      case LoopMode.one:
        return Icons.repeat_one;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Track?>(
      stream: widget.audio.currentTrackStream,
      builder: (context, snapshot) {
        final track = snapshot.data;
        if (track == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text(
                'Tidak ada lagu yang diputar.',
                style: TextStyle(color: VosikTheme.kTextSecondary),
              ),
            ),
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                track.album.isEmpty ? 'Now Playing' : track.album,
                style: const TextStyle(fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              centerTitle: true,
            ),
            body: Column(
              children: [
                _Artwork(url: track.thumbnail),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: VosikTheme.kTextPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: VosikTheme.kTextSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ListenableBuilder(
                        listenable: widget.library,
                        builder: (context, child) {
                          final liked = widget.library.isLiked(track.videoId);
                          return IconButton(
                            icon: Icon(
                              liked ? Icons.favorite : Icons.favorite_border,
                              color: liked
                                  ? VosikTheme.kAccent
                                  : VosikTheme.kTextSecondary,
                            ),
                            onPressed: () =>
                                widget.library.toggleLike(track),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SeekBar(audio: widget.audio),
                const SizedBox(height: 8),
                _Controls(audio: widget.audio, repeatIcon: _repeatIcon),
                const SizedBox(height: 8),
                const TabBar(
                  labelColor: VosikTheme.kTextPrimary,
                  unselectedLabelColor: VosikTheme.kTextSecondary,
                  indicatorColor: VosikTheme.kAccent,
                  tabs: [
                    Tab(text: 'Lyrics'),
                    Tab(text: 'Up Next'),
                    Tab(text: 'Sleep Timer'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _LyricsTab(
                        api: widget.api,
                        audio: widget.audio,
                        track: track,
                        scrollController: _lyricsScrollController,
                        onActiveIndex: _maybeScrollToLyric,
                        activeIndexFor: _activeLyricIndex,
                      ),
                      _UpNextTab(api: widget.api, audio: widget.audio),
                      _SleepTimerTab(
                        audio: widget.audio,
                        sleepTimer: widget.sleepTimer,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: url.isEmpty
              ? Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1DB954), Color(0xFF191414)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.music_note,
                    color: Colors.white70,
                    size: 72,
                  ),
                )
              : CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1DB954), Color(0xFF191414)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.music_note,
                      color: Colors.white70,
                      size: 72,
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1DB954), Color(0xFF191414)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.music_note,
                      color: Colors.white70,
                      size: 72,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar({required this.audio});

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
            final max = duration.inMilliseconds.toDouble();
            final value = position.inMilliseconds
                .toDouble()
                .clamp(0.0, max > 0 ? max : 1.0);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Slider(
                    value: max > 0 ? value : 0,
                    max: max > 0 ? max : 1,
                    onChanged: (v) =>
                        audio.seek(Duration(milliseconds: v.round())),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        VosikTheme.formatDurationFrom(position),
                        style: const TextStyle(
                          color: VosikTheme.kTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        VosikTheme.formatDurationFrom(duration),
                        style: const TextStyle(
                          color: VosikTheme.kTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.audio, required this.repeatIcon});

  final VosikAudioHandler audio;
  final IconData Function(LoopMode) repeatIcon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          StreamBuilder<bool>(
            stream: audio.shuffleModeStream,
            initialData: false,
            builder: (context, snapshot) {
              final shuffle = snapshot.data ?? false;
              return IconButton(
                icon: Icon(
                  Icons.shuffle,
                  color: shuffle
                      ? VosikTheme.kAccent
                      : VosikTheme.kTextSecondary,
                ),
                onPressed: () => audio.toggleShuffle(),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.skip_previous,
              color: VosikTheme.kTextPrimary,
              size: 36,
            ),
            onPressed: () => audio.skipToPrevious(),
          ),
          StreamBuilder<bool>(
            stream: audio.playingStream,
            initialData: false,
            builder: (context, snapshot) {
              final playing = snapshot.data ?? false;
              return Container(
                decoration: const BoxDecoration(
                  color: VosikTheme.kAccent,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  iconSize: 40,
                  icon: Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    if (playing) {
                      audio.pause();
                    } else {
                      audio.play();
                    }
                  },
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.skip_next,
              color: VosikTheme.kTextPrimary,
              size: 36,
            ),
            onPressed: () => audio.skipToNext(),
          ),
          StreamBuilder<LoopMode>(
            stream: audio.loopModeStream,
            initialData: LoopMode.off,
            builder: (context, snapshot) {
              final mode = snapshot.data ?? LoopMode.off;
              return IconButton(
                icon: Icon(
                  repeatIcon(mode),
                  color: mode == LoopMode.off
                      ? VosikTheme.kTextSecondary
                      : VosikTheme.kAccent,
                ),
                onPressed: () => audio.cycleRepeat(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LyricsTab extends StatelessWidget {
  const _LyricsTab({
    required this.api,
    required this.audio,
    required this.track,
    required this.scrollController,
    required this.onActiveIndex,
    required this.activeIndexFor,
  });

  final ApiService api;
  final VosikAudioHandler audio;
  final Track track;
  final ScrollController scrollController;
  final void Function(int activeIndex) onActiveIndex;
  final int Function(Lyrics lyrics, Duration position) activeIndexFor;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Lyrics>(
      future: api.getLyrics(
        videoId: track.videoId,
        title: track.title,
        artist: track.artist,
        duration: track.duration,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Text(
              'Lirik tidak tersedia.',
              style: TextStyle(color: VosikTheme.kTextSecondary),
            ),
          );
        }
        final lyrics = snapshot.data!;
        if (!lyrics.synced || lyrics.lines.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Text(
              lyrics.plainText.isEmpty
                  ? 'Lirik tidak tersedia.'
                  : lyrics.plainText,
              style: const TextStyle(
                color: VosikTheme.kTextPrimary,
                fontSize: 15,
                height: 1.6,
              ),
            ),
          );
        }
        return StreamBuilder<Duration>(
          stream: audio.positionStream,
          initialData: Duration.zero,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final activeIndex = activeIndexFor(lyrics, position);
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => onActiveIndex(activeIndex),
            );
            return ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
              itemCount: lyrics.lines.length,
              itemBuilder: (context, index) {
                final line = lyrics.lines[index];
                final isActive = index == activeIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    line.text,
                    style: TextStyle(
                      color: isActive
                          ? VosikTheme.kAccent
                          : VosikTheme.kTextSecondary,
                      fontSize: isActive ? 17 : 15,
                      fontWeight: isActive
                          ? FontWeight.bold
                          : FontWeight.normal,
                      height: 1.4,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _UpNextTab extends StatelessWidget {
  const _UpNextTab({required this.api, required this.audio});

  final ApiService api;
  final VosikAudioHandler audio;

  @override
  Widget build(BuildContext context) {
    final queue = audio.trackQueue;
    final currentIndex = audio.currentIndex;
    final currentTrack = queue.isNotEmpty && currentIndex >= 0
        ? queue[currentIndex]
        : null;

    return ListView(
      children: [
        if (queue.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Now Playing Queue',
              style: TextStyle(
                color: VosikTheme.kTextPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (var i = 0; i < queue.length; i++)
            Container(
              color: i == currentIndex
                  ? VosikTheme.kAccent.withValues(alpha: 0.12)
                  : null,
              child: TrackTile(
                track: queue[i],
                onTap: () => audio.playQueue(queue, i),
                trailing: i == currentIndex
                    ? const Icon(
                        Icons.equalizer,
                        color: VosikTheme.kAccent,
                        size: 20,
                      )
                    : null,
              ),
            ),
        ],
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(
            'Up Next',
            style: TextStyle(
              color: VosikTheme.kTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (currentTrack == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Tidak ada rekomendasi.',
              style: TextStyle(color: VosikTheme.kTextSecondary),
            ),
          )
        else
          FutureBuilder<List<Track>>(
            future: api.getUpNext(currentTrack.videoId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError || !(snapshot.hasData)) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Gagal memuat rekomendasi.',
                    style: TextStyle(color: VosikTheme.kTextSecondary),
                  ),
                );
              }
              final upNext = snapshot.data!;
              if (upNext.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Tidak ada rekomendasi.',
                    style: TextStyle(color: VosikTheme.kTextSecondary),
                  ),
                );
              }
              return Column(
                children: [
                  for (final track in upNext)
                    TrackTile(
                      track: track,
                      onTap: () => audio.playTrack(track),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _SleepTimerTab extends StatelessWidget {
  const _SleepTimerTab({required this.audio, required this.sleepTimer});

  final VosikAudioHandler audio;
  final SleepTimerService sleepTimer;

  static const _options = <Duration>[
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 60),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sleepTimer,
      builder: (context, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (sleepTimer.active) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VosikTheme.kCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.bedtime,
                      color: VosikTheme.kAccent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        sleepTimer.endOfTrack
                            ? 'Berhenti di akhir lagu ini'
                            : 'Sisa waktu: ${_formatRemaining(sleepTimer.remaining)}',
                        style: const TextStyle(
                          color: VosikTheme.kTextPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Sleep Timer',
              style: TextStyle(
                color: VosikTheme.kTextPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final option in _options)
              ListTile(
                title: Text(
                  '${option.inMinutes} menit',
                  style: const TextStyle(color: VosikTheme.kTextPrimary),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: VosikTheme.kTextSecondary,
                ),
                onTap: () => sleepTimer.start(option, audio: audio),
              ),
            ListTile(
              title: const Text(
                'End of track',
                style: TextStyle(color: VosikTheme.kTextPrimary),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: VosikTheme.kTextSecondary,
              ),
              onTap: () => sleepTimer.start(
                const Duration(hours: 12),
                endOfTrack: true,
                audio: audio,
              ),
            ),
            if (sleepTimer.active)
              ListTile(
                title: const Text(
                  'Off',
                  style: TextStyle(color: VosikTheme.kAccent),
                ),
                onTap: () => sleepTimer.cancel(),
              ),
          ],
        );
      },
    );
  }

  String _formatRemaining(Duration? remaining) {
    if (remaining == null) return '--:--';
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
