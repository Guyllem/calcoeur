import 'dart:convert';
import 'dart:io';

import 'package:calcoeur/features/surprises/presentation/message_view.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un message ne coupe jamais un mot, même sur un petit écran.
void main() {
  Future<RenderParagraph> show(
    WidgetTester tester,
    String text, {
    required double width,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(width: width - 64, child: SurpriseText(text)),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderParagraph>(find.byType(RichText));
  }

  testWidgets('un mot démesuré reste lisible, quitte à être coupé', (
    tester,
  ) async {
    final paragraph = await show(tester, 'Bravo' * 30, width: 320);
    expect(paragraph.text.style!.fontSize, greaterThanOrEqualTo(14));
  });

  final examples = jsonDecode(
    File('assets/personalization/messages.example.json').readAsStringSync(),
  ) as List<Object?>;
  final texts = [
    for (final example in examples) (example! as Map)['text'] as String,
    'Encouragements',
    'Affectueusement',
    'Félicitations !',
    'Anticonstitutionnellement',
  ];

  for (final width in [320.0, 360.0, 411.0]) {
    for (final scale in [1.0, 1.3, 1.5]) {
      testWidgets('largeur $width, texte × $scale', (tester) async {
        for (final text in texts) {
          final paragraph = await show(
            tester,
            text,
            width: width,
            scale: scale,
          );
          for (final word in RegExp(r'[^\s-]+-?').allMatches(text)) {
            final lines = {
              for (final box in paragraph.getBoxesForSelection(
                TextSelection(baseOffset: word.start, extentOffset: word.end),
              ))
                box.top.round(),
            };
            expect(
              lines,
              hasLength(1),
              reason: '« ${word[0]} » dans « $text »',
            );
          }
        }
      });
    }
  }
}
