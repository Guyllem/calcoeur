import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lecteur audio natif simulé, qui retient ce que l'app lui demande.
class FakeAudio extends AudioplayersPlatformInterface {
  /// Prend la place du lecteur du téléphone.
  FakeAudio() {
    AudioplayersPlatformInterface.instance = this;
    GlobalAudioplayersPlatformInterface.instance = _FakeGlobalAudio();
  }

  final _events = StreamController<AudioEvent>.broadcast();

  bool isPlaying = false;

  /// Nombre de sons chargés depuis le début.
  int loaded = 0;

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
  Future<void> resume(String playerId) async => isPlaying = loaded > 0;

  @override
  Future<void> pause(String playerId) async => isPlaying = false;

  @override
  Future<void> stop(String playerId) async => isPlaying = false;

  @override
  Future<int?> getCurrentPosition(String playerId) async => 250;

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
