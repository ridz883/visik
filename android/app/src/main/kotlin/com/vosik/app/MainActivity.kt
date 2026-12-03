package com.vosik.app

import com.ryanheise.audioservice.AudioServiceActivity

/// MainActivity Vosik.
///
/// Memakai AudioServiceActivity (audio_service) supaya audio service tetap
/// terhubung ke FlutterEngine yang sama saat activity di-destroy — ini yang
/// membuat playback tetap jalan di background setelah aplikasi ditutup
/// dari layar (bukan di-swipe dari recent apps).
class MainActivity : AudioServiceActivity()
