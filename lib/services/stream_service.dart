import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Resolve URL audio langsung dari YouTube **di perangkat** (bukan
/// lewat server).
///
/// Latar belakang: server Vercel tidak bisa resolve stream URL — endpoint
/// `player` YouTube mengembalikan `LOGIN_REQUIRED` ("Sign in to confirm
/// you're not a bot") untuk IP datacenter. Di HP user (IP rumahan)
/// resolve on-device ini kemungkinan besar tidak kena gate itu.
class StreamService {
  /// Timeout tiap resolve.
  static const timeout = Duration(seconds: 20);

  /// Mengembalikan URL stream audio (hanya-audio, bitrate tertinggi)
  /// untuk [videoId]. Throw [Exception] kalau tidak ada stream audio
  /// atau resolve gagal / timeout.
  Future<Uri> getAudioStreamUrl(String videoId) async {
    final yt = YoutubeExplode();
    try {
      final manifest = await yt.videos.streamsClient
          .getManifest(videoId)
          .timeout(timeout);
      final audioOnly = manifest.audioOnly;
      if (audioOnly.isEmpty) {
        throw Exception(
          'Tidak ada stream audio untuk video $videoId',
        );
      }
      return audioOnly.withHighestBitrate().url;
    } on Exception catch (e) {
      throw Exception('Gagal resolve audio $videoId: $e');
    } finally {
      yt.close();
    }
  }
}
