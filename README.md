# Vosik — Aplikasi Android Native (Flutter)

Aplikasi musik Android dengan UI ala Spotify, memakai backend web Vosik
(https://vosik.vercel.app) untuk metadata, pencarian, dan lirik. Audio
di-resolve on-device dari YouTube Music dan diputar lewat foreground
service Android — jadi tetap bunyi saat aplikasi di-background.

## Fitur v1

- **Home** — rak lagu + quick picks dari `/api/music/home`
- **Search** — `/api/music/search` (debounce 500 ms)
- **Player** — just_audio + queue, up-next otomatis dari `/api/music/up-next`,
  next/previous, seek, shuffle, repeat (off/all/one)
- **Background playback** — audio_service (foreground service + notifikasi
  media dengan kontrol play/pause/next/prev + artwork)
- **Lirik sinkron** — `/api/music/lyrics`, baris aktif mengikuti waktu lagu
- **Library** — like/unlike + riwayat putar (SharedPreferences)
- **Sleep timer** — 10/15/30/60 menit + end of track

Tidak ada di v1 (backlog v2): equalizer nyata.

## Arsitektur

```
lib/
  main.dart            # init AudioService + wiring service -> AppShell
  app_shell.dart       # bottom nav (Home/Search/Library) + MiniPlayer
  theme.dart           # tema gelap Spotify (#121212, aksen #1DB954)
  models/              # Track, HomeData/Shelf, Lyrics/LyricsLine
  services/
    api_service.dart       # HTTP ke https://vosik.vercel.app
    stream_service.dart    # youtube_explode_dart, resolve URL on-device
    audio_handler.dart     # BaseAudioHandler + just_audio, queue, auto-advance
    library_service.dart   # like + history (SharedPreferences)
    sleep_timer_service.dart
  screens/             # home, search, library, player (full screen)
  widgets/             # track_tile, shelf_section, mini_player
test/                  # unit test parsing API + library (13 test)
.github/workflows/build-apk.yml   # CI: analyze -> test -> build APK debug
```

Stream audio di-resolve **on-device** dengan `youtube_explode_dart`
(IP rumahan HP user). Jangan pindah resolve ke server: endpoint `player`
YouTube mengembalikan `LOGIN_REQUIRED` dari IP datacenter (sudah
terbukti saat probing 2026-12-02).

## Build APK

**Tidak bisa di-build di VM ini** — sandbox mengintersep TCP Java
sehingga Gradle tidak bisa bicara ke daemon-nya (terbukti, sudah dicoba
berulang kali, termasuk setelah `other_tcp` diubah ke Ask).

APK di-build oleh GitHub Actions:

1. Install Meta Muse GitHub App untuk repo ini.
2. Push project ini ke repo GitHub (branch `main`).
3. Workflow `.github/workflows/build-apk.yml` jalan otomatis:
   `flutter pub get` → `flutter analyze` → `flutter test` →
   `flutter build apk --debug` → APK di-upload sebagai artifact
   `vosik-debug-apk` (debug, bisa di-sideload tanpa keystore).
4. Download artifact, install APK di HP.

## Verifikasi lokal (VM)

```bash
flutter analyze --no-fatal-infos   # 0 error, 0 warning
flutter test                        # 13/13 passed
```

Catatan: `flutter analyze` (tanpa flag) di VM ini exit 1 karena 10
info `deprecated_member_use` untuk `package:flutter/material.dart` —
itu patch khusus SDK Flutter di VM ini (menganjurkan
`package:material_ui`), BUKAN Flutter stock. Di CI (Flutter stock
3.50.1) info itu tidak ada. Kode tetap memakai `material.dart` standar.

## Yang belum terverifikasi dari VM

- Build APK (hanya CI yang bisa, lihat di atas).
- Suara background di HP asli — arsitektur foreground service +
  `AudioServiceActivity` sudah lengkap, tapi pembuktian akhir hanya
  bisa dilakukan Ridho di HP-nya.
