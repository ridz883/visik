// Unit test parsing model dari fixture JSON asli API Vosik.
// Deterministik, tanpa network: fixture di test/fixtures/ adalah contoh
// respons live https://vosik.vercel.app yang dipotong secukupnya
// (home: item per shelf max 4, quickPickCandidates max 6;
// up-next: 10 track pertama; search & lyrics utuh).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vosik/models/home_data.dart';
import 'package:vosik/models/lyrics.dart';
import 'package:vosik/models/track.dart';

Map<String, dynamic> _fixture(String name) {
  final raw = File('test/fixtures/$name.json').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

void main() {
  group('Track.fromJson', () {
    test('parsing lagu search (bentuk asli)', () {
      final json = _fixture('search');
      final results = (json['results'] as List)
          .cast<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();

      expect(results, hasLength(20));
      final december = results.firstWhere(
        (t) => t.videoId == 'A3du2DGwtuI',
      );
      expect(december.title, 'December');
      expect(december.artist, 'Neck Deep');
      expect(december.album, "Life's Not Out To Get You");
      expect(december.duration, 219);
      expect(december.type, 'SONG');
      expect(december.thumbnail, startsWith('https://'));
    });

    test('toleran: item playlist tanpa videoId pakai playlistId', () {
      final json = _fixture('home');
      final shelves = (json['shelves'] as List)
          .cast<Map<String, dynamic>>()
          .map(Shelf.fromJson)
          .toList();
      final first = shelves.first.items.first;
      expect(first.type, 'PLAYLIST');
      expect(first.videoId, startsWith('RDCLAK'));
      expect(first.title, 'Christmas Hits');
    });

    test('toleran: duration null di shelf home jadi 0', () {
      final json = _fixture('home');
      final shelves = (json['shelves'] as List)
          .cast<Map<String, dynamic>>()
          .map(Shelf.fromJson)
          .toList();
      final songMixes =
          shelves.firstWhere((s) => s.title == 'Song mixes');
      expect(songMixes.items, isNotEmpty);
      // Semua item shelf home di respons asli ber-duration null.
      expect(songMixes.items.every((t) => t.duration == 0), isTrue);
    });

    test('toleran: field kosong / tipe lain', () {
      final empty = Track.fromJson({});
      expect(empty.videoId, '');
      expect(empty.title, '');
      expect(empty.duration, 0);

      final stringy = Track.fromJson({
        'videoId': 'abc',
        'title': 'X',
        'artist': 'Y',
        'album': 'Album String',
        'duration': '219',
        'thumbnail': null,
        'type': null,
      });
      expect(stringy.duration, 219);
      expect(stringy.album, 'Album String');
      expect(stringy.thumbnail, '');

      final fromArtists = Track.fromJson({
        'videoId': 'abc',
        'artists': [
          {'name': 'Artis List'},
        ],
      });
      expect(fromArtists.artist, 'Artis List');
    });

    test('toJson round-trip', () {
      final track = Track.fromJson(
        (_fixture('search')['results'] as List).first
            as Map<String, dynamic>,
      );
      final again = Track.fromJson(track.toJson());
      expect(again, track);
      expect(again.duration, track.duration);
    });
  });

  group('HomeData.fromJson', () {
    test('shelves + quickPicks dari quickPickCandidates', () {
      final home = HomeData.fromJson(_fixture('home'));
      expect(home.shelves, hasLength(11));
      expect(home.shelves.first.title, 'The holiday season');
      expect(home.quickPicks, hasLength(6));
      // quickPickCandidates adalah lagu utuh (bukan playlist).
      expect(home.quickPicks.every((t) => t.videoId.isNotEmpty), isTrue);
      expect(home.quickPicks.every((t) => t.duration > 0), isTrue);
      expect(home.quickPicks.first.title, 'everything u are');
    });
  });

  group('UpNext', () {
    test('daftar track dari key "tracks"', () {
      final json = _fixture('upnext');
      final tracks = (json['tracks'] as List)
          .cast<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
      expect(tracks, hasLength(10));
      expect(tracks.first.videoId, 'VyPwEZTIpVc');
      expect(tracks.first.title, 'Wish You Were Here');
      expect(tracks.first.duration, 249);
    });
  });

  group('Lyrics.fromJson', () {
    test('lirik synced pakai timeSec (detik) -> startMs', () {
      final lyrics = Lyrics.fromJson(_fixture('lyrics'));
      expect(lyrics.synced, isTrue);
      expect(lyrics.source, 'ytmusic');
      expect(lyrics.lines, hasLength(55));
      expect(lyrics.lines.first.text, '♪');
      expect(lyrics.lines.first.startMs, 0);
      // timeSec 5.04 -> 5040 ms.
      expect(lyrics.lines[1].startMs, 5040);
      expect(
        lyrics.lines[1].text,
        "Stumbled 'round the block a thousand times",
      );
      expect(lyrics.lines.last.startMs, 209100);
      expect(lyrics.plainText, contains('long, lonely December'));
    });

    test('lineAt mengembalikan baris aktif', () {
      final lyrics = Lyrics.fromJson(_fixture('lyrics'));
      expect(lyrics.lineAt(const Duration(seconds: 6))?.text,
          "Stumbled 'round the block a thousand times");
      expect(lyrics.lineAt(Duration.zero)?.text, '♪');
    });

    test('toleran: tanpa lines jadi tidak synced + plainText kosong', () {
      final lyrics = Lyrics.fromJson({'source': 'x'});
      expect(lyrics.synced, isFalse);
      expect(lyrics.lines, isEmpty);
      expect(lyrics.plainText, '');
    });
  });
}
