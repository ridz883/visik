/// Satu lagu / item yang bisa diputar.
///
/// Bentuk JSON mengikuti API Vosik (`https://vosik.vercel.app/api/music/*`),
/// yang membungkus `ytmusic-api`:
/// ```json
/// {
///   "videoId": "A3du2DGwtuI",
///   "title": "December",
///   "artist": "Neck Deep",
///   "artists": [{"artistId": "UC...", "name": "Neck Deep"}],
///   "album": {"albumId": "MPREb_...", "name": "Life's Not Out To Get You"},
///   "duration": 219,
///   "thumbnail": "https://...",
///   "type": "SONG",
///   "explicit": true,
///   "kind": "TRACK"
/// }
/// ```
///
/// Catatan dari respons asli:
/// * `duration` adalah detik (int), tapi di shelf home selalu `null`.
/// * `album` bisa `null` (shelf home) atau object `{albumId, name}`.
/// * Item shelf bisa berupa playlist/album (`kind: PLAYLIST/ALBUM`,
///   tanpa `videoId`, ada `playlistId`/`albumId`) — [videoId] memakai
///   `playlistId`/`albumId` sebagai fallback supaya tetap jadi id unik,
///   dan [type] membedakan jenisnya (`SONG` vs `PLAYLIST` vs `ALBUM`).
/// * `kind` hanya ada di sebagian endpoint (search/home), `type` ada di
///   semua endpoint — keduanya dibaca, `type` diutamakan.
class Track {
  /// YouTube videoId. Untuk item playlist/album berisi `playlistId`/
  /// `albumId` sebagai fallback (lihat dokumentasi class).
  final String videoId;

  final String title;
  final String artist;
  final String album;

  /// Durasi dalam detik. 0 kalau API tidak memberikannya (mis. shelf home).
  final int duration;

  final String thumbnail;

  /// `SONG`, `PLAYLIST`, `ALBUM`, ... (dari field `type`, fallback `kind`).
  final String type;

  const Track({
    required this.videoId,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.thumbnail,
    required this.type,
  });

  /// Toleran terhadap field kosong/null — tidak pernah throw karena
  /// satu field hilang.
  factory Track.fromJson(Map<String, dynamic> json) {
    // album bisa: null | String | Map {name}.
    var album = '';
    final rawAlbum = json['album'];
    if (rawAlbum is Map<String, dynamic>) {
      album = rawAlbum['name']?.toString() ?? '';
    } else if (rawAlbum is String) {
      album = rawAlbum;
    }

    // artist bisa hilang tapi `artists` (list) ada.
    var artist = json['artist']?.toString() ?? '';
    if (artist.isEmpty && json['artists'] is List) {
      final artists = json['artists'] as List;
      if (artists.isNotEmpty && artists.first is Map) {
        artist = (artists.first as Map)['name']?.toString() ?? '';
      }
    }

    return Track(
      videoId: json['videoId']?.toString() ??
          json['playlistId']?.toString() ??
          json['albumId']?.toString() ??
          '',
      title: json['title']?.toString() ?? '',
      artist: artist,
      album: album,
      duration: _parseDuration(json['duration']),
      thumbnail: json['thumbnail']?.toString() ?? '',
      type: json['type']?.toString() ?? json['kind']?.toString() ?? '',
    );
  }

  static int _parseDuration(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  Map<String, dynamic> toJson() => {
        'videoId': videoId,
        'title': title,
        'artist': artist,
        'album': album,
        'duration': duration,
        'thumbnail': thumbnail,
        'type': type,
      };

  @override
  bool operator ==(Object other) =>
      other is Track && other.videoId == videoId;

  @override
  int get hashCode => videoId.hashCode;

  @override
  String toString() => 'Track($videoId, $title — $artist)';
}
