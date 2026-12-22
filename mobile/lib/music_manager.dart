import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'game_controller.dart';

class MusicManager extends ChangeNotifier {
  MusicManager(this._controller) {
    _controller.addListener(_handleStateChange);
  }

  final GameController _controller;
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  String? _lastTopCardId;
  int? _lastDeckCount;
  String? _lastMove;
  String _activeTrack = 'bgm.mp3';
  bool _muted = false;
  bool _ready = false;

  bool get muted => _muted;

  Future<void> initialize() async {
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(0.32);
      // SFX must not request transient audio focus and pause the background music.
      await _sfxPlayer.setAudioContext(AudioContext(
        android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ));
      _ready = true;
      await _playActiveTrack();
    } catch (_) {
      // Audio should never prevent the game from starting on unsupported devices.
    }
  }

  void _handleStateChange() {
    final state = _controller.state;
    final game = GameController.mapData(state?['game']);
    final top = GameController.mapData(game['topCard']);
    final topId = top['id']?.toString();
    final deckCount = (game['deckCount'] as num?)?.toInt();
    final move = game['lastMove']?.toString();
    if (_lastTopCardId != null && topId != null && topId != _lastTopCardId) { unawaited(_playSfx('card_play.wav')); }
    if (_lastDeckCount != null && deckCount != null && deckCount < _lastDeckCount!) { unawaited(_playSfx('card_draw.wav')); }
    if (_lastMove != move && move != null && move.toUpperCase().contains('UNO')) { unawaited(_playSfx('uno_alert.wav')); }
    _lastTopCardId = topId;
    _lastDeckCount = deckCount;
    _lastMove = move;
    final room = GameController.mapData(state?['room']);
    final players = (room['players'] as List? ?? [])
        .map((item) => GameController.mapData(item));
    final isPlaying = room['status'] == 'playing';
    final hasLowHand = players.any((player) {
      final count = player['cardCount'];
      return count is num && count > 0 && count <= 2;
    });

    // Menu, lobby, dan permainan memakai BGM yang sama. Lagu kritis hanya
    // selama ada pemain dengan 2 kartu atau kurang.
    final nextTrack = isPlaying && hasLowHand ? 'critical.mp3' : 'bgm.mp3';
    if (nextTrack == _activeTrack) return;
    _activeTrack = nextTrack;
    if (!_muted && _ready) unawaited(_playActiveTrack());
    notifyListeners();
  }

  Future<void> _playSfx(String file) async {
    if (_muted) return;
    try { await _sfxPlayer.stop(); await _sfxPlayer.play(AssetSource('audio/$file'), mode: PlayerMode.lowLatency); } catch (_) {}
  }

  Future<void> _playActiveTrack() async {
    if (!_ready || _muted) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$_activeTrack'));
    } catch (_) {
      // Keep gameplay available even if a device cannot play audio.
    }
  }

  Future<void> toggleMuted() async {
    _muted = !_muted;
    if (_muted) {
      await _player.stop();
      await _sfxPlayer.stop();
    } else {
      await _playActiveTrack();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.removeListener(_handleStateChange);
    unawaited(_player.dispose());
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }
}
