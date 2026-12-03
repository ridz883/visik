import 'track.dart';

/// Data halaman home dari `GET /api/music/home?gl=ID`.
///
/// Bentuk asli:
/// ```json
/// {
///   "shelves": [{"id": "...", "title": "...", "items": [Track, ...]}],
///   "quickPickCandidates": [Track, ...],
///   "source": "ytmusic-api"
/// }
/// ```
/// Perhatian: API **tidak** punya field `quickPicks` — quick picks diambil
/// dari `quickPickCandidates` (list lagu utuh). Field `shelves` berisi
/// rak-rak campuran lagu/playlist/album.
class HomeData {
  /// Lagu pilihan cepat (dari `quickPickCandidates` di JSON).
  final List<Track> quickPicks;

  /// Rak-rak home (judul + item).
  final List<Shelf> shelves;

  const HomeData({required this.quickPicks, required this.shelves});

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final quickPicksRaw =
        json['quickPicks'] ?? json['quickPickCandidates'] ?? [];
    final shelvesRaw = json['shelves'] ?? [];
    return HomeData(
      quickPicks: _trackList(quickPicksRaw),
      shelves: (shelvesRaw is List)
          ? shelvesRaw
              .whereType<Map<String, dynamic>>()
              .map(Shelf.fromJson)
              .toList()
          : const [],
    );
  }

  static List<Track> _trackList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList();
  }
}

/// Satu rak di home: judul + daftar item.
class Shelf {
  final String title;
  final List<Track> items;

  const Shelf({required this.title, required this.items});

  factory Shelf.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] ?? [];
    return Shelf(
      title: json['title']?.toString() ?? '',
      items: (itemsRaw is List)
          ? itemsRaw
              .whereType<Map<String, dynamic>>()
              .map(Track.fromJson)
              .toList()
          : const [],
    );
  }
}
