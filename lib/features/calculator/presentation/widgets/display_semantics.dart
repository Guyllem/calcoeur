import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../domain/expression_speech.dart';
import '../../domain/number_text.dart';
import '../calculator_controller.dart';
import 'display_message.dart';

/// Ce que TalkBack lit et peut faire dans l'affichage.
///
/// L'expression se lit comme on la dit, puis le résultat ou l'erreur. Chaque
/// changement est annoncé.
class DisplaySemantics extends StatelessWidget {
  const DisplaySemantics({
    super.key,
    required this.controller,
    required this.onCopy,
    required this.onPaste,
    required this.child,
  });

  final CalculatorController controller;
  final VoidCallback onCopy;
  final VoidCallback onPaste;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) {
      final entry = controller.entry;
      final number = entry.result ?? controller.preview;
      return MergeSemantics(
        child: Semantics(
          container: true,
          label: entry.isEmpty
              ? 'Rien de saisi'
              : speakExpression(controller.expression),
          child: Semantics(
            liveRegion: true,
            value: switch ((controller.failure, number)) {
              (final failure?, _) => failure.error.message,
              (_, final number?) =>
                'égale ${speakResult(NumberText.of(number))}',
              _ => null,
            },
            onMoveCursorBackwardByCharacter: (_) =>
                controller.moveCaret(entry.caret - 1),
            onMoveCursorForwardByCharacter: (_) =>
                controller.moveCaret(entry.caret + 1),
            customSemanticsActions: {
              const CustomSemanticsAction(label: 'Copier'): onCopy,
              const CustomSemanticsAction(label: 'Coller'): onPaste,
            },
            child: child,
          ),
        ),
      );
    },
    child: ExcludeSemantics(child: child),
  );
}
