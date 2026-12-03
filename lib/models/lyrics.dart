/// Lirik dari `GET /api/music/lyrics`.
///
/// Bentuk asli:
/// ```json
/// {
///   "synced": true,
///   "lines": [{"timeSec": 5.04, "text": "Stumbled 'round ..."}],
///   "plainText": "♪\nStumbled 'round ...",
///   "source": "ytmusic"
/// }
/// ```
/// Perhatian: timestamp memakai **`timeSec`** (detik, bisa desimal),
/// bukan `startMs`/`start`/`time`. [LyricsLine.startMs] adalah hasil
/// konversi `(timeSec * 1000).round()` — `fromJson` tetap menerima
/// `startMs`/`start`/`time` kalau suatu saat API berubah.
class LyricsLine {
  final String text;

  /// Waktu mulai baris, dalam milidetik.
  final int startMs;

  const LyricsLine({required this.text, required this.startMs});

  factory LyricsLine.fromJson(Map<String, dynamic> json) {
    final text = json['text']?.toString() ?? '';
    int startMs;
    if (json['startMs'] is num) {
      startMs = (json['startMs'] as num).toInt();
    } else if (json['timeSec'] is num) {
      startMs = ((json['timeSec'] as num) * 1000).round();
    } else if (json['start'] is num) {
      // `start` diasumsikan detik (seperti timeSec).
      startMs = ((json['start'] as num) * 1000).round();
    } else if (json['time'] is num) {
      startMs = ((json['time'] as num) * 1000).round();
    } else {
      startMs = 0;
    }
    return LyricsLine(text: text, startMs: startMs);
  }

  Map<String, dynamic> toJson() => {'text': text, 'startMs': startMs};
}

class Lyrics {
  /// `true` kalau ada lirik tersinkron (punya timestamp per baris).
  final bool synced;

  /// Sumber lirik, mis. `ytmusic`.
  final String source;

  /// Baris lirik tersinkron. Kosong kalau tidak synced.
  final List<LyricsLine> lines;

  /// Seluruh lirik sebagai teks biasa (baris dipisah `\n`).
  final String plainText;

  const Lyrics({
    required this.synced,
    required this.source,
    required this.lines,
    required this.plainText,
  });

  factory Lyrics.fromJson(Map<String, dynamic> json) {
    final linesRaw = json['lines'];
    final lines = (linesRaw is List)
        ? linesRaw
            .whereType<Map<String, dynamic>>()
            .map(LyricsLine.fromJson)
            .toList()
        : const <LyricsLine>[];
    final plainText = json['plainText']?.toString() ??
        lines.map((l) => l.text).join('\n');
    return Lyrics(
      synced: json['synced'] is bool
          ? json['synced'] as bool
          : lines.isNotEmpty,
      source: json['source']?.toString() ?? '',
      lines: lines,
      plainText: plainText,
    );
  }

  /// Baris lirik yang sedang aktif pada [position], atau `null` kalau
  /// belum ada baris yang mulai / lirik tidak synced.
  LyricsLine? lineAt(Duration position) {
    if (lines.isEmpty) return null;
    LyricsLine? current;
    for (final line in lines) {
      if (line.startMs <= position.inMilliseconds) {
        current = line;
      } else {
        break;
      }
    }
    return current;
  }
}
