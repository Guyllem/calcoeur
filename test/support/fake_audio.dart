import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lecteur audio natif simulé, qui retient ce que l'app lui demande.
class FakeAudio extends AudioplayersPlatformInterface {
  /// Prend la place du lecteur du téléphone.
  FakeAudio() {
    AudioLogger.logLevel = AudioLogLevel.none;
    AudioplayersPlatformInterface.instance = this;
    GlobalAudioplayersPlatformInterface.instance = _FakeGlobalAudio();
  }

  final _events = StreamController<AudioEvent>.broadcast();

  bool isPlaying = false;

  /// Vrai tant que le lecteur coupe la musique des autres apps. Comme sur
  /// Android, une simple pause ne la leur rend pas.
  bool hasFocus = false;

  /// La priorité demandée sur les sons des autres apps.
  AndroidAudioFocus? focus;

  /// Vrai si aucun son ne peut être lu.
  bool isBroken = false;

  /// Nombre de sons chargés depuis le début.
  int loaded = 0;

  /// Où en est la lecture, en millisecondes. Elle n'avance que si le son se joue.
  int _position = 0;

  /// Une autre app prend le son. Comme sur Android, le lecteur se tait sans
  /// prévenir l'app.
  void interrupt() => isPlaying = hasFocus = false;

  /// Le son arrive au bout.
  void complete() {
    isPlaying = false;
    _events.add(const AudioEvent(eventType: AudioEventType.complete));
  }

  @override
  Stream<AudioEvent> getEventStream(String playerId) => _events.stream;

  @override
  Future<void> setSourceBytes(
    String playerId,
    Uint8List bytes, {
    String? mimeType,
  }) async {
    if (isBroken) {
      return _events.addError(PlatformException(code: 'AndroidAudioError'));
    }
    loaded++;
    _events
      ..add(
        const AudioEvent(
          eventType: AudioEventType.duration,
          duration: Duration(seconds: 1),
        ),
      )
      ..add(
        const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true),
      );
  }

  @override
  Future<void> setAudioContext(String playerId, AudioContext context) async =>
      focus = context.android.audioFocus;

  @override
  Future<void> resume(String playerId) async =>
      isPlaying = hasFocus = loaded > 0;

  @override
  Future<void> pause(String playerId) async => isPlaying = false;

  @override
  Future<void> stop(String playerId) async => isPlaying = hasFocus = false;

  @override
  Future<int?> getCurrentPosition(String playerId) async =>
      isPlaying ? _position += 4 : _position;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeGlobalAudio extends Fake
    implements GlobalAudioplayersPlatformInterface {
  @override
  Future<void> init() async {}

  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
}
