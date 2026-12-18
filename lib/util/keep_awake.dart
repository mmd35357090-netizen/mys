import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while any watched video is playing.
class KeepAwake {
  static final Map<VideoPlayerController, VoidCallback> _w = {};
  static bool _on = false;

  static void watch(VideoPlayerController c) {
    if (_w.containsKey(c)) return;
    void l() => _sync();
    _w[c] = l;
    c.addListener(l);
  }

  static void unwatch(VideoPlayerController c) {
    final l = _w.remove(c);
    if (l != null) {
      try {
        c.removeListener(l);
      } catch (_) {}
    }
    _sync();
  }

  static void _sync() {
    bool playing = false;
    for (final c in _w.keys) {
      try {
        if (c.value.isPlaying) {
          playing = true;
          break;
        }
      } catch (_) {}
    }
    if (playing == _on) return;
    _on = playing;
    try {
      playing ? WakelockPlus.enable() : WakelockPlus.disable();
    } catch (_) {}
  }
}
