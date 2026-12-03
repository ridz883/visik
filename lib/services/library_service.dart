import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

/// Lagu yang disukai + riwayat putar, tersimpan lokal.
///
/// Penyimpanan: `shared_preferences`, dua key berisi JSON list of [Track]:
/// * `vosik_liked` — lagu yang di-like.
/// * `vosik_history` — riwayat putar, terbaru dulu, maksimal 50.
///
/// Panggil [init] sekali sebelum dipakai (atau biarkan method-methodnya
/// init otomatis secara lazy).
class LibraryService extends ChangeNotifier {
  static const String likedKey = 'vosik_liked';
  static const String historyKey = 'vosik_history';

  /// Batas riwayat putar.
  static const int maxHistory = 50;

  SharedPreferences? _prefs;
  List<Track> _liked = [];
  List<Track> _history = [];

  /// `true` setelah [init] berhasil.
  bool get initialized => _prefs != null;

  List<Track> get likedTracks => List.unmodifiable(_liked);

  List<Track> get history => List.unmodifiable(_history);

  bool isLiked(String videoId) =>
      _liked.any((t) => t.videoId == videoId);

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    _liked = _readList(likedKey);
    _history = _readList(historyKey);
  }

  Future<void> toggleLike(Track track) async {
    await _ensureInit();
    if (isLiked(track.videoId)) {
      _liked.removeWhere((t) => t.videoId == track.videoId);
    } else {
      _liked.add(track);
    }
    await _save(likedKey, _liked);
    notifyListeners();
  }

  /// Tambah [track] ke paling atas riwayat (hapus duplikat lama dulu,
  /// potong ke [maxHistory]).
  Future<void> addToHistory(Track track) async {
    await _ensureInit();
    _history.removeWhere((t) => t.videoId == track.videoId);
    _history.insert(0, track);
    if (_history.length > maxHistory) {
      _history = _history.sublist(0, maxHistory);
    }
    await _save(historyKey, _history);
    notifyListeners();
  }

  Future<void> _ensureInit() async {
    if (_prefs == null) await init();
  }

  List<Track> _readList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(String key, List<Track> tracks) async {
    await _prefs?.setString(
      key,
      jsonEncode(tracks.map((t) => t.toJson()).toList()),
    );
  }
}
