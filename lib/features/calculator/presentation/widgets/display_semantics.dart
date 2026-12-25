import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../domain/expression_speech.dart';
import '../../domain/number_text.dart';
import '../calculator_controller.dart';
import 'display_message.dart';
import 'display_metrics.dart';

/// Ce que TalkBack lit et peut faire dans l'affichage : l'expression, comme on
/// la dit, puis le résultat.
///
/// Le résultat s'annonce de lui-même après « = », tout comme une erreur ou un
/// message bref. Android ne guette que les changements de libellé : tout y est.
class DisplaySemantics extends StatelessWidget {
  const DisplaySemantics({
    super.key,
    required this.controller,
    required this.metrics,
    required this.notice,
    required this.onCopy,
    required this.onPaste,
  });

  final CalculatorController controller;
  final DisplayMetrics metrics;

  /// Le message bref en cours, qui passe devant le résultat.
  final String? notice;
  final VoidCallback onCopy;
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final entry = controller.entry;
      final number = entry.result ?? controller.preview;
      final message = notice ?? controller.failure?.error.message;
      final spoken = number == null ? null : speakResult(NumberText.of(number));
      final outcome = switch (spoken) {
        _ when message != null => message,
        null => null,
        _ => entry.isAnswered ? 'égale $spoken' : 'aperçu : $spoken',
      };
      final actions = {
        const CustomSemanticsAction(label: 'Copier'): onCopy,
        const CustomSemanticsAction(label: 'Coller'): onPaste,
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: entry.isEmpty
                ? 'Rien de saisi'
                : speakExpression(controller.expression),
            onMoveCursorBackwardByCharacter: (_) =>
                controller.moveCaret(entry.caret - 1),
            onMoveCursorForwardByCharacter: (_) =>
                controller.moveCaret(entry.caret + 1),
            customSemanticsActions: actions,
            child: SizedBox(
              height: metrics.numberTop(isAnswered: entry.isAnswered),
            ),
          ),
          if (outcome != null)
            Expanded(
              child: Semantics(
                container: true,
                liveRegion: message != null || entry.isAnswered,
                label: outcome,
                customSemanticsActions: actions,
              ),
            ),
        ],
      );
    },
  );
}
