import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../domain/surprise.dart';
import 'sound_button.dart';

/// Un message, en grand, avec son bouton de lecture s'il a un son.
class MessageView extends StatelessWidget {
  const MessageView(this.message, {super.key});

  final MessageSurprise message;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
      child: Column(
        spacing: 36,
        children: [
          SurpriseText(message.text),
          if (message.audio case final audio?) SoundButton(audio),
        ],
      ),
    ),
  );
}

/// Le texte d'une surprise : plus il est court, plus il est grand.
class SurpriseText extends StatelessWidget {
  const SurpriseText(this.text, {super.key});

  final String text;

  double get _size => switch (text.characters.length) {
    <= 3 => 88,
    <= 16 => 46,
    <= 48 => 36,
    <= 110 => 29,
    _ => 23,
  };

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Text(
      text,
      textAlign: TextAlign.center,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
      style: Velvet.text(_size, weight: FontWeight.w600, height: 1.28),
    ),
  );
}
