import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vosik/models/track.dart';
import 'package:vosik/services/library_service.dart';

Track track(String id, [String title = 'Lagu']) => Track(
      videoId: id,
      title: '$title $id',
      artist: 'Artis',
      album: 'Album',
      duration: 200,
      thumbnail: '',
      type: 'SONG',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('toggleLike tambah lalu hapus', () async {
    final lib = LibraryService();
    await lib.init();

    expect(lib.isLiked('abc'), isFalse);
    await lib.toggleLike(track('abc'));
    expect(lib.isLiked('abc'), isTrue);
    expect(lib.likedTracks, hasLength(1));
    expect(lib.likedTracks.first.title, 'Lagu abc');

    await lib.toggleLike(track('abc'));
    expect(lib.isLiked('abc'), isFalse);
    expect(lib.likedTracks, isEmpty);
  });

  test('like tersimpan dan terbaca instance baru (persistensi)', () async {
    final lib = LibraryService();
    await lib.init();
    await lib.toggleLike(track('aaa'));
    await lib.toggleLike(track('bbb'));

    final lib2 = LibraryService();
    await lib2.init();
    expect(lib2.isLiked('aaa'), isTrue);
    expect(lib2.isLiked('bbb'), isTrue);
    expect(lib2.likedTracks, hasLength(2));
  });

  test('history: terbaru dulu, tanpa duplikat, max 50', () async {
    final lib = LibraryService();
    await lib.init();

    await lib.addToHistory(track('1'));
    await lib.addToHistory(track('2'));
    await lib.addToHistory(track('1')); // putar ulang -> naik ke atas
    expect(
      lib.history.map((t) => t.videoId).toList(),
      ['1', '2'],
    );

    for (var i = 0; i < 55; i++) {
      await lib.addToHistory(track('h$i'));
    }
    expect(lib.history, hasLength(LibraryService.maxHistory));
    expect(lib.history.first.videoId, 'h54');
    expect(lib.history.last.videoId, 'h5');
  });
}
