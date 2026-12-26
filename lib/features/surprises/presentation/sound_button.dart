import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/app_window.dart';
import '../../../core/theme/velvet.dart';
import '../../../core/widgets/stroke_icon.dart';

/// Lit et met en pause le son d'un message.
///
/// Le son s'arrête dès que le message se referme et quand l'app passe en
/// arrière-plan, où la musique d'une autre app peut alors reprendre.
class SoundButton extends StatefulWidget {
  const SoundButton(this.asset, {super.key});

  final String asset;

  @override
  State<SoundButton> createState() => _SoundButtonState();
}

class _SoundButtonState extends State<SoundButton> {
  static const _size = 84.0;

  /// À quel rythme vérifier que le son avance.
  static const _checkInterval = Duration(seconds: 2);

  final _player = AudioPlayer();
  final _progress = ValueNotifier<double>(0);
  late final AppLifecycleListener _lifecycle;
  late final List<StreamSubscription<void>> _subscriptions;
  Animation<double>? _route;

  /// Ce que la personne a demandé, sans attendre la réponse du lecteur.
  bool _isPlaying = false;
  bool _isBroken = false;
  Duration _duration = Duration.zero;
  Timer? _check;
  double? _checked;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop);
    _subscriptions = [
      _player.onDurationChanged.listen(
        (duration) => _duration = duration,
        onError: _ignore,
      ),
      _player.onPositionChanged.listen(_follow, onError: _ignore),
      _player.onPlayerComplete.listen((_) => _rewind(), onError: _ignore),
    ];
  }

  /// Un son illisible fait échouer [_play], qui s'en charge.
  void _ignore(Object error) {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route?.removeStatusListener(_stopWhenClosing);
    _route = ModalRoute.of(context)?.animation
      ?..addStatusListener(_stopWhenClosing);
  }

  @override
  void dispose() {
    if (_isPlaying) AppWindow.keepAwake(isAwake: false);
    _check?.cancel();
    _route?.removeStatusListener(_stopWhenClosing);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _lifecycle.dispose();
    _progress.dispose();
    _player.dispose().ignore();
    super.dispose();
  }

  void _stopWhenClosing(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _pause();
  }

  void _follow(Duration position) {
    if (!_isPlaying || _duration == Duration.zero) return;
    _progress.value = position.inMilliseconds / _duration.inMilliseconds;
  }

  /// Garde l'écran allumé tant que le son se joue : sa mise en veille mettrait
  /// l'app en arrière-plan et le couperait.
  void _setPlaying(bool isPlaying) {
    setState(() => _isPlaying = isPlaying);
    AppWindow.keepAwake(isAwake: isPlaying);
    _checked = null;
    _check?.cancel();
    if (isPlaying) _check = Timer.periodic(_checkInterval, _pauseIfStuck);
  }

  /// Se met en pause si le son n'avance plus : quand une autre app prend la
  /// priorité, le lecteur se tait sans le dire.
  void _pauseIfStuck(Timer _) {
    if (_duration == Duration.zero) return;
    if (_progress.value == _checked) return _pause();
    _checked = _progress.value;
  }

  void _rewind() {
    _progress.value = 0;
    _setPlaying(false);
  }

  void _toggle() {
    unawaited(HapticFeedback.lightImpact());
    _isPlaying ? _pause() : unawaited(_play());
  }

  void _pause() {
    if (!_isPlaying) return;
    _setPlaying(false);
    _player.pause().ignore();
  }

  /// Revient au début et libère le lecteur : une simple pause garderait la
  /// priorité sur les sons des autres apps.
  void _stop() {
    _pause();
    if (_duration == Duration.zero) return;
    _duration = Duration.zero;
    _progress.value = 0;
    _player.release().ignore();
  }

  Future<void> _play() async {
    _setPlaying(true);
    try {
      _player.source == null ? await _load() : await _player.resume();
    } catch (_) {
      if (!mounted) return;
      _isBroken = true;
      _setPlaying(false);
    }
  }

  /// Lit le son en mémoire : ni copie sur le disque, ni souci de nom de fichier.
  Future<void> _load() async {
    final sound = await DefaultAssetBundle.of(context).load(widget.asset);
    if (!mounted || !_isPlaying) return;
    await _player.play(
      BytesSource(Uint8List.sublistView(sound)),
      ctx: AudioContext(
        android: const AudioContextAndroid(
          audioFocus: AndroidAudioFocus.gainTransient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isBroken) {
      return Text(
        'Le son n’a pas voulu se lancer.',
        style: Velvet.text(16, color: Velvet.mist),
      );
    }
    return Semantics(
      button: true,
      label: _isPlaying ? 'Mettre en pause' : 'Écouter',
      excludeSemantics: true,
      onTap: _toggle,
      child: GestureDetector(
        onTap: _toggle,
        child: CustomPaint(
          foregroundPainter: _ProgressPainter(_progress),
          child: Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Velvet.mauve,
              shape: BoxShape.circle,
            ),
            child: StrokeIcon(
              _isPlaying ? StrokeGlyph.pause : StrokeGlyph.play,
              size: 36,
            ),
          ),
        ),
      ),
    );
  }
}

/// L'avancée de la lecture, autour du bouton.
class _ProgressPainter extends CustomPainter {
  const _ProgressPainter(this.progress) : super(repaint: progress);

  static const _width = 4.0;

  final ValueNotifier<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0) return;
    canvas.drawArc(
      (Offset.zero & size).deflate(_width / 2),
      -math.pi / 2,
      2 * math.pi * progress.value.clamp(0, 1),
      false,
      Paint()
        ..color = Velvet.rose
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) => false;
}
