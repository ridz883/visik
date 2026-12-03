import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio_handler.dart';

/// Sleep timer: menghentikan playback setelah durasi tertentu, atau
/// setelah track yang sedang diputar selesai.
///
/// * Mode durasi: hitung mundur tiap detik ([remaining] diperbarui +
///   [notifyListeners] tiap detik), saat habis panggil `audio.pause()`.
/// * Mode [endOfTrack]: dengarkan [VosikAudioHandler.trackCompletedStream]
///   dan pause setelah track selesai (timer durasi tetap jalan sebagai
///   batas atas kalau [duration] diberikan — di sini durasi wajib ada
///   sebagai fallback keamanan).
class SleepTimerService extends ChangeNotifier {
  Timer? _timer;
  StreamSubscription<void>? _trackCompletedSub;
  Duration? _remaining;
  bool _endOfTrack = false;
  VosikAudioHandler? _audio;

  bool get active => _timer != null || _trackCompletedSub != null;

  /// Sisa waktu (mode durasi). Null kalau timer tidak aktif.
  Duration? get remaining => _remaining;

  bool get endOfTrack => _endOfTrack;

  /// Mulai timer.
  ///
  /// * [duration]: durasi hitung mundur. Untuk mode [endOfTrack] ini
  ///   jadi batas atas — kalau track tidak selesai-selesai, playback
  ///   tetap dihentikan saat durasi habis.
  /// * [endOfTrack]: `true` = berhenti setelah track selesai, bukan
  ///   tepat saat durasi habis.
  void start(
    Duration duration, {
    bool endOfTrack = false,
    required VosikAudioHandler audio,
  }) {
    cancel();
    _audio = audio;
    _endOfTrack = endOfTrack;
    _remaining = duration;

    if (endOfTrack) {
      _trackCompletedSub = audio.trackCompletedStream.listen((_) {
        // Track selesai -> hentikan playback & timer.
        unawaited(_finish());
      });
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _remaining;
      if (left == null) return;
      _remaining = left - const Duration(seconds: 1);
      if (_remaining! <= Duration.zero) {
        unawaited(_finish());
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    unawaited(_trackCompletedSub?.cancel());
    _trackCompletedSub = null;
    _remaining = null;
    _endOfTrack = false;
    _audio = null;
    notifyListeners();
  }

  Future<void> _finish() async {
    final audio = _audio;
    _timer?.cancel();
    _timer = null;
    await _trackCompletedSub?.cancel();
    _trackCompletedSub = null;
    _remaining = null;
    _endOfTrack = false;
    _audio = null;
    if (audio != null) {
      await audio.pause();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_trackCompletedSub?.cancel());
    super.dispose();
  }
}
