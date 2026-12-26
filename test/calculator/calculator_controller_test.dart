import 'package:calcoeur/core/numbers/calc_error.dart';
import 'package:calcoeur/core/numbers/decimal.dart';
import 'package:calcoeur/features/calculator/data/calculator_storage.dart';
import 'package:calcoeur/features/calculator/domain/angle_unit.dart';
import 'package:calcoeur/features/calculator/domain/entry.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:calcoeur/features/calculator/presentation/calculator_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakePreferences preferences;
  late CalculatorController controller;

  setUp(() {
    preferences = FakePreferences();
    controller = CalculatorController(CalculatorStorage(preferences));
  });

  void type(String text) => readText(text)!.forEach(controller.press);
  void solve(String text) {
    type(text);
    controller.evaluate();
  }

  String entry() => writeText(controller.expression);

  group('résultat en direct', () {
    test('apparaît dès que l’expression est complète', () {
      type('2+3');
      expect(controller.preview, Decimal.fromInt(5));
      controller.press(Operator.times);
      expect(controller.preview, isNull);
    });

    test('se tait pour un simple nombre et pour une erreur', () {
      type('12');
      expect(controller.preview, isNull);
      type('÷0');
      expect(controller.preview, isNull);
      expect(controller.failure, isNull);
    });

    test('montre la valeur d’une constante seule', () {
      controller.press(Constant.pi);
      expect(controller.preview, isNotNull);
    });
  });

  group('égal', () {
    test('affiche le résultat et l’ajoute à l’historique', () {
      solve('2+3');
      expect(controller.entry.result, Decimal.fromInt(5));
      expect(controller.history.value.single.result, Decimal.fromInt(5));
    });

    test('un second appui ne change rien', () {
      solve('2+3');
      controller.evaluate();
      expect(controller.history.value, hasLength(1));
    });

    test('un simple nombre ne remplit pas l’historique', () {
      solve('12');
      expect(controller.history.value, isEmpty);
    });

    test('une erreur garde la saisie, puis disparaît à l’appui suivant', () {
      solve('5÷0');
      expect(controller.failure!.error, CalcError.divisionByZero);
      expect(entry(), '5 ÷ 0');
      controller.press(const DigitToken(4));
      expect(controller.failure, isNull);
      expect(controller.preview, Decimal.tryParse('1.25'));
    });

    test('sans rien à calculer, ne fait rien', () {
      controller.evaluate();
      expect(controller.failure, isNull);
      expect(controller.entry.isAnswered, isFalse);
    });
  });

  group('degrés et radians', () {
    test('changer d’unité recalcule le résultat en direct', () {
      type('sin(90)');
      expect(controller.preview, Decimal.one);
      controller.toggleAngleUnit();
      expect(controller.angleUnit.value, AngleUnit.radians);
      expect(controller.preview, isNot(Decimal.one));
    });

    test('changer d’unité rouvre un calcul d’angle déjà résolu', () {
      solve('sin(90)');
      controller.toggleAngleUnit();
      expect(controller.entry.isAnswered, isFalse);
      expect(entry(), 'sin(90)');
    });

    test('changer d’unité laisse en place un calcul sans angle', () {
      solve('2+3');
      controller.toggleAngleUnit();
      expect(controller.entry.isAnswered, isTrue);
    });
  });

  group('mémoire', () {
    test('M+ et M− terminent le calcul et cumulent', () {
      type('2×3');
      controller.addToMemory();
      type('4');
      controller.addToMemory();
      type('1');
      controller.subtractFromMemory();
      expect(controller.memory.value, Decimal.fromInt(9));
      controller.recallMemory();
      expect(entry(), '9');
      controller.clearMemory();
      expect(controller.memory.value, isNull);
    });

    test('M+ sur une expression incomplète signale l’erreur', () {
      type('2×');
      controller.addToMemory();
      expect(controller.failure!.error, CalcError.incomplete);
      expect(controller.memory.value, isNull);
    });

    test('MR sans mémoire ne fait rien', () {
      controller.recallMemory();
      expect(controller.entry.isEmpty, isTrue);
    });
  });

  group('Ans', () {
    test('reprend le dernier résultat avec toute sa précision', () {
      solve('1÷3');
      type('3×');
      controller.insertAnswer();
      controller.evaluate();
      expect(controller.copy(), '1');
      controller
        ..press(Operator.minus)
        ..press(const DigitToken(1))
        ..evaluate();
      expect(controller.copy(), '0');
    });

    test('sans résultat, ne fait rien', () {
      controller.insertAnswer();
      expect(controller.entry.isEmpty, isTrue);
    });
  });

  group('historique', () {
    test('garde l’écriture montrée à l’écran', () {
      type('1005×2');
      controller
        ..moveCaret(1)
        ..erase()
        ..evaluate();
      expect(entry(), '5 × 2');
      final line = controller.history.value.single;
      expect(writeText(line.expression), '5 × 2');
    });

    test('une ligne remplace la saisie', () {
      solve('2+3');
      type('7');
      controller.reuse(controller.history.value.single);
      expect(entry(), '2 + 3');
      expect(controller.preview, Decimal.fromInt(5));
    });

    test('un calcul d’angle revient avec son unité', () {
      solve('sin(90)');
      controller
        ..clear()
        ..toggleAngleUnit();
      final line = controller.history.value.single;
      type('4×');
      controller.reuse(line);
      expect(controller.angleUnit.value, AngleUnit.radians);

      controller
        ..clear()
        ..reuse(line);
      expect(controller.angleUnit.value, AngleUnit.degrees);
      expect(controller.preview, Decimal.one);
    });

    test('effacer une ligne reprise rend le calcul inachevé et son unité', () {
      controller.toggleAngleUnit();
      solve('cos(π)');
      controller
        ..clear()
        ..toggleAngleUnit();
      type('sin(30)');
      controller.reuse(controller.history.value.single);
      expect(controller.angleUnit.value, AngleUnit.radians);

      controller.erase();
      expect(entry(), 'sin(30)');
      expect(controller.angleUnit.value, AngleUnit.degrees);
      expect(controller.preview, Decimal.tryParse('0.5'));

      controller.cancelPress();
      expect(entry(), 'cos(π)');
      expect(controller.angleUnit.value, AngleUnit.radians);

      controller
        ..erase()
        ..toggleAngleUnit()
        ..press(Postfix.square)
        ..erase();
      expect(entry(), 'sin(30)');
      expect(
        controller.angleUnit.value,
        AngleUnit.radians,
        reason: 'une unité choisie depuis à la main l’emporte',
      );
    });

    test('des lignes reprises de suite s’effacent chacune avec son unité', () {
      solve('2+3');
      controller.toggleAngleUnit();
      solve('cos(π)');
      controller
        ..clear()
        ..toggleAngleUnit();
      final [inRadians, withoutAngle] = controller.history.value;
      type('sin(30)');
      controller
        ..reuse(inRadians)
        ..reuse(withoutAngle)
        ..erase();
      expect(entry(), 'cos(π)');
      expect(controller.angleUnit.value, AngleUnit.radians);

      controller.erase();
      expect(entry(), 'sin(30)');
      expect(controller.angleUnit.value, AngleUnit.degrees);
    });

    test('AC garde l’unité d’une ligne reprise, même si l’on efface', () {
      controller.toggleAngleUnit();
      solve('cos(π)');
      controller
        ..clear()
        ..toggleAngleUnit()
        ..reuse(controller.history.value.single)
        ..clear()
        ..erase();
      expect(controller.angleUnit.value, AngleUnit.radians);

      type('5');
      controller.erase();
      expect(controller.angleUnit.value, AngleUnit.radians);
    });

    test('un calcul sans angle laisse l’unité en place', () {
      solve('2+3');
      controller
        ..clear()
        ..toggleAngleUnit()
        ..reuse(controller.history.value.single);
      expect(entry(), '2 + 3');
      expect(controller.angleUnit.value, AngleUnit.radians);
    });

    test('une ligne complète un calcul qui attend un nombre', () {
      solve('2+3');
      type('4×');
      controller.reuse(controller.history.value.single);
      expect(entry(), '4 × 5');
    });

    test('garde les calculs les plus récents d’abord, dans une limite', () {
      for (var i = 0; i < CalculatorController.historyLimit + 5; i++) {
        solve('$i+1');
      }
      final history = controller.history.value;
      expect(history, hasLength(CalculatorController.historyLimit));
      expect(
        history.first.result,
        Decimal.fromInt(CalculatorController.historyLimit + 5),
      );
    });

    test('s’efface en entier, et l’effacement s’annule', () {
      solve('2+3');
      final before = controller.history.value;
      expect(controller.canRestoreHistory, isFalse);
      controller.clearHistory();
      expect(controller.history.value, isEmpty);
      expect(controller.canRestoreHistory, isTrue);
      controller.restoreHistory();
      expect(controller.history.value, before);
      expect(controller.canRestoreHistory, isFalse);
    });

    test('un nouveau calcul confirme l’effacement', () {
      solve('2+3');
      controller.clearHistory();
      solve('4×5');
      expect(controller.canRestoreHistory, isFalse);
      expect(controller.history.value, hasLength(1));
    });
  });

  group('coller', () {
    test('accepte un calcul', () {
      expect(controller.paste('1 234.5 + 1'), isTrue);
      expect(entry(), '1234,5 + 1');
    });

    test('refuse un calcul démesuré, même collé en plusieurs fois', () {
      String sum(int terms) => List.filled(terms, '1').join('+');
      expect(controller.paste(sum(5000)), isFalse);
      expect(controller.entry.isEmpty, isTrue);

      expect(controller.paste(sum(400)), isTrue);
      expect(controller.preview, Decimal.fromInt(400));
      controller.press(Operator.plus);
      expect(controller.paste(sum(400)), isFalse);
    });

    test('refuse le reste sans toucher à la saisie', () {
      type('12');
      expect(controller.paste('bonjour'), isFalse);
      expect(entry(), '12');
    });
  });

  test('copier donne le résultat, sinon l’expression', () {
    type('1000×2');
    expect(controller.copy(), '1000 × 2');
    controller.evaluate();
    expect(controller.copy(), '2000');
  });

  group('un appui repris par un geste du système ne laisse pas de trace', () {
    test('sur un chiffre', () {
      type('12');
      final before = controller.entry;
      controller
        ..press(const DigitToken(7))
        ..cancelPress();
      expect(controller.entry, same(before));
    });

    test('sur « = »', () {
      solve('1+1');
      type('2+3');
      controller
        ..evaluate()
        ..cancelPress();
      expect(entry(), '2 + 3');
      expect(controller.history.value, hasLength(1));
      expect(controller.lastAnswer.value, Decimal.fromInt(2));
    });

    test('sur plusieurs touches à la fois', () {
      type('12');
      final before = controller.entry;
      for (final digit in [4, 5, 6]) {
        controller.press(DigitToken(digit));
      }
      for (var i = 0; i < 3; i++) {
        controller.cancelPress();
      }
      expect(controller.entry, same(before));
    });

    test('sur la mémoire', () {
      type('5');
      controller
        ..addToMemory()
        ..clearMemory()
        ..cancelPress();
      expect(controller.memory.value, Decimal.fromInt(5));
      controller
        ..addToMemory()
        ..cancelPress();
      expect(controller.memory.value, Decimal.fromInt(5));
    });
  });

  test('un calcul plus rapide que le lancement ne perd rien', () async {
    solve('1+1');
    solve('2+2');
    await pumpEventQueue();

    final next = CalculatorController(CalculatorStorage(preferences));
    final restoring = next.restore();
    next
      ..paste('3+3')
      ..evaluate()
      ..toggleAngleUnit();
    await restoring;
    await pumpEventQueue();
    expect(next.history.value, hasLength(3));
    expect(next.angleUnit.value, AngleUnit.radians);

    final later = CalculatorController(CalculatorStorage(preferences));
    await later.restore();
    expect(later.history.value, hasLength(3));
    expect(later.angleUnit.value, AngleUnit.radians);
  });

  test(
    'un appui repris pendant le lancement n’efface rien de retenu',
    () async {
      solve('2+3');
      controller.addToMemory();
      await pumpEventQueue();

      final next = CalculatorController(CalculatorStorage(preferences));
      final restoring = next.restore();
      next.press(const DigitToken(7));
      await restoring;
      next.cancelPress();
      expect(next.memory.value, Decimal.fromInt(5));
      expect(next.history.value, hasLength(1));
    },
  );

  test('un lancement ne dépasse pas la limite de l’historique', () async {
    for (var i = 0; i < CalculatorController.historyLimit; i++) {
      solve('$i+1');
    }
    await pumpEventQueue();

    final next = CalculatorController(CalculatorStorage(preferences));
    final restoring = next.restore();
    next
      ..paste('5+5')
      ..evaluate();
    await restoring;
    final history = next.history.value;
    expect(history, hasLength(CalculatorController.historyLimit));
    expect(history.first.result, Decimal.fromInt(10));
  });

  group('la saisie gardée par Android', () {
    final kept = const Entry.empty().insertAll(readText('2+3')!);

    test('revient si aucun appui ne l’a devancée', () {
      controller.resume(kept);
      expect(entry(), '2 + 3');
    });

    test('s’efface devant un appui plus rapide, même « AC »', () {
      controller
        ..clear()
        ..resume(kept);
      expect(controller.entry.isEmpty, isTrue);

      controller
        ..press(const DigitToken(7))
        ..resume(kept);
      expect(entry(), '7');
    });

    test('rend « Ans » avec son résultat', () {
      controller.resume(kept.answer(Decimal.fromInt(5)));
      expect(controller.lastAnswer.value, Decimal.fromInt(5));
    });
  });

  test('effacer en continu s’arrête au début et devant un résultat', () {
    type('12+34');
    controller.moveCaret(2);
    expect(controller.canKeepErasing, isTrue);
    controller.moveCaret(0);
    expect(controller.canKeepErasing, isFalse);
    controller.evaluate();
    expect(controller.canKeepErasing, isFalse);
  });

  test('tout est retrouvé au lancement suivant', () async {
    solve('1÷3');
    controller
      ..addToMemory()
      ..toggleAngleUnit();
    await pumpEventQueue();

    final next = CalculatorController(CalculatorStorage(preferences));
    await next.restore();
    expect(next.angleUnit.value, AngleUnit.radians);
    expect(next.memory.value, controller.memory.value);
    expect(next.history.value.single.result, controller.entry.result);
    expect(writeText(next.history.value.single.expression), '1 ÷ 3');
    next.insertAnswer();
    expect(next.entry.isEmpty, isFalse);
  });

  test('des préférences illisibles n’empêchent rien', () async {
    preferences.values.addAll({
      'calculator.memory': 'abc',
      'calculator.angleUnit': 'grades',
      'calculator.history': ['{', '{"tokens":["zut"],"result":"1"}', '[]'],
    });
    await controller.restore();
    expect(controller.memory.value, isNull);
    expect(controller.angleUnit.value, AngleUnit.degrees);
    expect(controller.history.value, isEmpty);
  });

  test('un stockage en panne n’empêche rien', () async {
    controller = CalculatorController(
      CalculatorStorage(FakePreferences(broken: true)),
    );
    await controller.restore();
    solve('2+3');
    controller
      ..addToMemory()
      ..clearMemory()
      ..toggleAngleUnit();
    await pumpEventQueue();
    expect(controller.entry.result, Decimal.fromInt(5));
  });
}
