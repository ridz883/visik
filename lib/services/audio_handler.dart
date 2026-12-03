import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';
import 'api_service.dart';
import 'stream_service.dart';

/// Audio handler Vosik: playback + background service.
///
/// Arsitektur:
/// * `just_audio` ([AudioPlayer]) memutar satu [AudioSource.uri] per lagu.
///   URL audio di-resolve on-device oleh [StreamService]
///   (youtube_explode_dart) — bukan lewat server.
/// * `audio_service` ([BaseAudioHandler]) mengekspos playback ke notifikasi
///   media / lock screen / headset. Queue dikelola sendiri sebagai
///   `List<Track>` dan disinkronkan ke `queue`/`mediaItem` audio_service
///   sebagai `MediaItem`.
/// * Saat lagu selesai: lanjut ke queue berikutnya; kalau queue habis,
///   ambil up-next dari [ApiService] dan lanjutkan otomatis.
///
/// CATATAN KONTRAK: class ini sengaja **tidak** memakai mixin
/// `QueueHandler`. Mixin itu sudah mendefinisikan `queue` sebagai
/// `BehaviorSubject<List<MediaItem>>`, sehingga getter kontrak
/// `List<Track> get queue` tidak bisa dikompilasi bersamaan.
/// Perilaku queue (skip/next/previous, sinkronisasi `MediaItem`) tetap
/// diimplementasikan manual di sini, termasuk override [skipToQueueItem].
class VosikAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player;
  final StreamService _streams;
  final ApiService _api;

  List<Track> _queue = [];
  int _currentIndex = 0;
  Track? _currentTrack;
  bool _shuffleEnabled = false;
  bool _handlingCompletion = false;

  /// Jumlah kegagalan resolve beruntun — pembatas supaya satu queue
  /// yang semuanya gagal tidak memutar tanpa henti.
  int _failedAttempts = 0;

  final _currentTrackController = StreamController<Track?>.broadcast();
  final _errorController = StreamController<String?>.broadcast();
  final _trackCompletedController = StreamController<void>.broadcast();

  VosikAudioHandler({
    AudioPlayer? player,
    StreamService? streamService,
    ApiService? apiService,
  })  : _player = player ?? AudioPlayer(),
        _streams = streamService ?? StreamService(),
        _api = apiService ?? ApiService() {
    _currentTrackController.onListen = () {
      final current = _currentTrack;
      if (current != null) _currentTrackController.add(current);
    };
    _player.playbackEventStream.listen((_) => _updatePlaybackState());
    _player.playerStateStream.listen((_) => _updatePlaybackState());
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        unawaited(_onTrackCompleted());
      }
    });
    // Konfigurasi sesi audio untuk background (fire-and-forget).
    unawaited(_configureSession());
  }

  // ------------------------------------------------------------------
  // Stream & getter yang diekspos ke UI (kontrak).
  // ------------------------------------------------------------------

  /// Track yang sedang diputar (null kalau belum ada).
  Stream<Track?> get currentTrackStream => _currentTrackController.stream;

  /// Track yang sedang diputar saat ini (nilai terakhir).
  Track? get currentTrack => _currentTrack;

  Stream<Duration> get positionStream => _player.positionStream;

  Stream<Duration?> get durationStream => _player.durationStream;

  Stream<bool> get playingStream => _player.playingStream;

  Stream<LoopMode> get loopModeStream => _player.loopModeStream;

  Stream<bool> get shuffleModeStream => _player.shuffleModeEnabledStream;

  /// Pesan error terakhir (mis. resolve URL gagal). UI menampilkan
  /// sebagai snackbar/toast.
  Stream<String?> get errorStream => _errorController.stream;

  /// Fire setiap kali satu track selesai diputar (dipakai sleep timer
  /// mode end-of-track).
  Stream<void> get trackCompletedStream => _trackCompletedController.stream;

  /// Queue lagu (salinan read-only). Urutan = urutan putar (kecuali
  /// shuffle aktif, yang memilih acak saat advance).
  ///
  /// PENYIMPANGAN DARI KONTRAK AWAL: kontrak meminta nama `queue`, tapi
  /// `BaseAudioHandler` sudah mendefinisikan `queue` sebagai
  /// `BehaviorSubject<List<MediaItem>>` (dibaca sistem Android untuk
  /// notifikasi media), sehingga getter `List<Track> get queue` tidak
  /// bisa dikompilasi. Daftar track diekspos sebagai [trackQueue];
  /// `queue` (bawaan audio_service) tetap disinkronkan sebagai
  /// `MediaItem` dan bisa dibaca via `handler.queue.value`.
  List<Track> get trackQueue => List.unmodifiable(_queue);

  int get currentIndex => _currentIndex;

  // ------------------------------------------------------------------
  // Pemutaran.
  // ------------------------------------------------------------------

  /// Putar [track]. Kalau [queue] diberikan, jadikan itu queue dan cari
  /// posisi [track] di dalamnya; kalau tidak, queue menjadi `[track]`.
  Future<void> playTrack(Track track, {List<Track>? queue}) async {
    if (queue != null) {
      _queue = List.of(queue);
      final index =
          _queue.indexWhere((t) => t.videoId == track.videoId);
      await _playAt(index >= 0 ? index : 0);
    } else {
      _queue = [track];
      await _playAt(0);
    }
  }

  /// Putar [queue] mulai dari [index].
  Future<void> playQueue(List<Track> queue, int index) async {
    if (queue.isEmpty) return;
    _queue = List.of(queue);
    await _playAt(index.clamp(0, _queue.length - 1));
  }

  @override
  Future<void> play() async {
    if (_currentTrack == null && _queue.isNotEmpty) {
      await _playAt(_currentIndex.clamp(0, _queue.length - 1));
      return;
    }
    await _ensureSessionActive();
    await _player.play();
    await _updatePlaybackState();
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    await _updatePlaybackState();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    if (_queue.isEmpty) return;
    if (_currentIndex < _queue.length - 1) {
      final next = _shuffleEnabled
          ? _randomNextIndex()
          : _currentIndex + 1;
      await _playAt(next);
    } else {
      // Queue habis: coba sambung dengan up-next dari API.
      final appended = await _appendUpNext();
      if (appended) {
        await _playAt(_currentIndex + 1);
      } else {
        await stop();
      }
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_queue.isEmpty) return;
    // Kalau sudah lewat 3 detik, kembali ke awal lagu saja.
    if (_player.position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      await _playAt(_currentIndex - 1);
    } else {
      await seek(Duration.zero);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _playAt(index);
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await _updatePlaybackState();
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (_) {
      // Abaikan — sesi tidak kritis saat stop.
    }
  }

  Future<void> toggleShuffle() async {
    _shuffleEnabled = !_shuffleEnabled;
    await _player.setShuffleModeEnabled(_shuffleEnabled);
  }

  /// Siklus repeat: off -> all -> one -> off.
  Future<void> cycleRepeat() async {
    final next = switch (_player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _player.setLoopMode(next);
  }

  /// Bebaskan resource. Panggil saat handler tidak dipakai lagi.
  Future<void> dispose() async {
    await _player.dispose();
    await _currentTrackController.close();
    await _errorController.close();
    await _trackCompletedController.close();
  }

  // ------------------------------------------------------------------
  // Internal.
  // ------------------------------------------------------------------

  /// Siapkan track ke-[index]: update mediaItem + queue audio_service,
  /// lalu resolve & putar.
  Future<void> _playAt(int index, {bool autoplay = true}) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    final track = _queue[index];
    _currentTrack = track;
    _currentTrackController.add(track);
    mediaItem.add(_toMediaItem(track));
    queue.add(_queue.map(_toMediaItem).toList());
    await _updatePlaybackState();
    await _playCurrent(autoplay: autoplay);
  }

  /// Resolve URL audio untuk [_currentTrack] lalu set sebagai source
  /// just_audio. Kalau gagal: laporkan ke [errorStream] dan coba track
  /// berikutnya (tidak crash).
  Future<void> _playCurrent({bool autoplay = true}) async {
    final track = _currentTrack;
    if (track == null) return;
    try {
      await _ensureSessionActive();
      final url = await _streams.getAudioStreamUrl(track.videoId);
      final duration = await _player.setAudioSource(
        AudioSource.uri(url, tag: _toMediaItem(track)),
      );
      mediaItem.add(
        _toMediaItem(track, duration: duration ?? _player.duration),
      );
      if (autoplay) await _player.play();
      _failedAttempts = 0;
      await _updatePlaybackState();
    } catch (e) {
      _errorController.add('Gagal memutar "${track.title}": $e');
      _failedAttempts++;
      if (_failedAttempts > 10) {
        // Terlalu banyak gagal beruntun — berhenti daripada loop.
        await _player.pause();
        await _updatePlaybackState();
        return;
      }
      await skipToNext();
    }
  }

  Future<void> _onTrackCompleted() async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;
    try {
      _trackCompletedController.add(null);
      if (_player.loopMode == LoopMode.one) {
        // Fallback kalau just_audio tidak me-loop sendiri.
        await _player.seek(Duration.zero);
        await _player.play();
        return;
      }
      if (_currentIndex < _queue.length - 1) {
        final next = _shuffleEnabled
            ? _randomNextIndex()
            : _currentIndex + 1;
        await _playAt(next);
      } else if (_player.loopMode == LoopMode.all) {
        await _playAt(0);
      } else {
        final appended = await _appendUpNext();
        if (appended) {
          await _playAt(_currentIndex + 1);
        } else {
          await _player.pause();
          await _updatePlaybackState();
        }
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  /// Ambil up-next dari API untuk track saat ini, buang yang sudah ada
  /// di queue, lalu append. Return `true` kalau ada lagu baru.
  Future<bool> _appendUpNext() async {
    final current = _currentTrack;
    if (current == null) return false;
    try {
      final next = await _api.getUpNext(current.videoId);
      final known = _queue.map((t) => t.videoId).toSet();
      final fresh = next
          .where((t) => t.videoId.isNotEmpty && !known.contains(t.videoId))
          .toList();
      if (fresh.isEmpty) return false;
      _queue.addAll(fresh);
      queue.add(_queue.map(_toMediaItem).toList());
      return true;
    } catch (_) {
      return false;
    }
  }

  int _randomNextIndex() {
    if (_queue.length <= 1) return _currentIndex;
    var next = _currentIndex;
    while (next == _currentIndex) {
      next = Random().nextInt(_queue.length);
    }
    return next;
  }

  MediaItem _toMediaItem(Track track, {Duration? duration}) {
    return MediaItem(
      id: track.videoId,
      album: track.album.isEmpty ? null : track.album,
      title: track.title.isEmpty ? 'Unknown title' : track.title,
      artist: track.artist.isEmpty ? null : track.artist,
      duration: duration ??
          (track.duration > 0
              ? Duration(seconds: track.duration)
              : null),
      artUri: track.thumbnail.isEmpty
          ? null
          : Uri.tryParse(track.thumbnail),
    );
  }

  Future<void> _updatePlaybackState() async {
    final playing = _player.playing;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        processingState: _mapProcessingState(_player.processingState),
        playing: playing,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        updatePosition: _player.position,
        queueIndex: _queue.isEmpty ? null : _currentIndex,
      ),
    );
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  /// Konfigurasi sesi audio untuk background: atribut musik + fokus
  /// audio `gain`. Dijalankan sekali saat handler dibuat.
  Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            flags: AndroidAudioFlags.none,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: true,
        ),
      );
    } catch (_) {
      // Sesi audio tidak tersedia (mis. platform tak didukung) — lanjut
      // tanpa konfigurasi eksplisit; just_audio memakai default-nya.
    }
  }

  Future<void> _ensureSessionActive() async {
    try {
      final session = await AudioSession.instance;
      await session.setActive(true);
    } catch (_) {
      // Abaikan — playback tetap dicoba.
    }
  }
}
