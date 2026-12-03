import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/home_data.dart';
import '../models/lyrics.dart';
import '../models/track.dart';

/// Client HTTP untuk backend Vosik (`https://vosik.vercel.app`,
/// Next.js + `ytmusic-api`, tanpa API key).
///
/// Bentuk respons ( diverifikasi 2026-12-02 dari server live):
/// * home    -> `{"shelves": [...], "quickPickCandidates": [...]}`
/// * search  -> `{"results": [Track, ...]}`
/// * up-next -> `{"tracks": [Track, ...]}`
/// * lyrics  -> `{"synced": bool, "lines": [{"timeSec", "text"}],
///   "plainText": ..., "source": ...}`
class ApiService {
  static const baseUrl = 'https://vosik.vercel.app';

  /// Timeout tiap request.
  static const timeout = Duration(seconds: 20);

  final http.Client _client;

  /// [client] bisa di-inject (mis. untuk test); default `http.Client()`.
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<HomeData> getHome({String gl = 'ID'}) async {
    final json = await _getJson(
      Uri.parse('$baseUrl/api/music/home').replace(
        queryParameters: {'gl': gl},
      ),
    );
    return HomeData.fromJson(json);
  }

  /// [type] mengikuti API web: `songs`, `albums`, `artists`, `playlists`.
  Future<List<Track>> search(String query, {String type = 'songs'}) async {
    final json = await _getJson(
      Uri.parse('$baseUrl/api/music/search').replace(
        queryParameters: {'q': query, 'type': type},
      ),
    );
    return _trackList(json['results'] ?? json['tracks']);
  }

  Future<List<Track>> getUpNext(String videoId, {String gl = 'ID'}) async {
    final json = await _getJson(
      Uri.parse('$baseUrl/api/music/up-next').replace(
        queryParameters: {'videoId': videoId, 'gl': gl},
      ),
    );
    return _trackList(json['tracks'] ?? json['results']);
  }

  Future<Lyrics> getLyrics({
    required String videoId,
    required String title,
    required String artist,
    required int duration,
  }) async {
    final json = await _getJson(
      Uri.parse('$baseUrl/api/music/lyrics').replace(
        queryParameters: {
          'videoId': videoId,
          'title': title,
          'artist': artist,
          'duration': duration.toString(),
        },
      ),
    );
    return Lyrics.fromJson(json);
  }

  List<Track> _trackList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on Exception catch (e) {
      throw Exception('Gagal menghubungi Vosik API ($uri): $e');
    }
    if (response.statusCode != 200) {
      throw Exception(
        'Vosik API mengembalikan status ${response.statusCode} '
        'untuk $uri',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons Vosik API bukan JSON object untuk $uri');
    }
    return decoded;
  }
}
