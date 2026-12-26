import 'package:calcoeur/core/numbers/decimal.dart';
import 'package:calcoeur/features/calculator/domain/entry.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:flutter_test/flutter_test.dart';

/// Les touches du clavier, une par caractère.
const _keys = <String, Token>{
  ',': Punctuation.comma,
  'E': Punctuation.exponent,
  '(': Punctuation.open,
  ')': Punctuation.close,
  '+': Operator.plus,
  '-': Operator.minus,
  '*': Operator.times,
  '/': Operator.divide,
  '^': Operator.power,
  'C': Operator.combinations,
  'R': Operator.nthRoot,
  '√': Prefix.squareRoot,
  's': MathFunction.sin,
  '²': Postfix.square,
  '!': Postfix.factorial,
  '%': Postfix.percent,
  'π': Constant.pi,
};

Token _key(String key) => _keys[key] ?? DigitToken(int.parse(key));

extension on Entry {
  /// Appuie sur une touche par caractère.
  Entry type(String keys) =>
      keys.split('').fold(this, (entry, key) => entry.insert(_key(key)));

  String get text => writeText(parseExpression(tokens));
}

void main() {
  Entry type(String keys) => const Entry.empty().type(keys);

  group('zéros et virgule', () {
    test('la virgule n’écrit que la virgule', () {
      expect(type(',5').tokens, [Punctuation.comma, const DigitToken(5)]);
    });

    test('les zéros inutiles disparaissent', () {
      expect(type('007').text, '7');
      expect(type('5+007').text, '5 + 7');
      expect(type('00').text, '0');
      expect(type('10').text, '10');
      expect(type('0,05').text, '0,05');
      expect(type('1,500').text, '1,500');
      expect(type('2E05').text, '2E5');
    });

    test('un zéro saisi seul est conservé devant un opérateur', () {
      expect(type('0*5').text, '0 × 5');
      expect(type('0^2').text, '0^2');
    });

    test('une seule virgule par nombre, y compris au milieu', () {
      expect(type('1,5,2').text, '1,52');
      expect(type('1,5').moveCaret(1).type(',').text, '1,5');
      expect(type('1,5^2,5').text, '1,5^2,5');
    });

    test('pas de virgule dans un exposant de dix', () {
      expect(type('2E3,5').text, '2E35');
      expect(type('2E-3,5').text, '2E−35');
      expect(type('12,5').moveCaret(1).type('E').text, '12,5');
    });
  });

  group('effacement', () {
    test('chaque effacement annule exactement un appui', () {
      const keys = '05,3+-*√16)(2²π,7E-2';
      final states = [const Entry.empty()];
      for (final key in keys.split('')) {
        final next = states.last.type(key);
        if (!identical(next, states.last)) states.add(next);
      }
      var entry = states.last;
      for (final expected in states.reversed.skip(1)) {
        entry = entry.erase();
        expect(entry.tokens, expected.tokens);
        expect(entry.caret, expected.caret);
      }
      expect(entry.isEmpty, isTrue);
      expect(entry.erase(), same(entry));
    });

    test('après un déplacement, efface l’élément à gauche du curseur', () {
      final entry = type('123').moveCaret(2).erase();
      expect(entry.text, '13');
      expect(entry.caret, 1);
    });

    test('au début, ne fait rien', () {
      final entry = type('12').moveCaret(0);
      expect(entry.erase(), same(entry));
    });

    test('au milieu, ne retire que l’élément effacé', () {
      final digit = type('1005').moveCaret(1).erase();
      expect(digit.tokens, hasLength(3));
      expect(digit.type('2').text, '2005');

      final function = type('s30)+2').moveCaret(1).erase();
      expect(function.tokens, hasLength(5));
      expect(function.type('(').text, '(30) + 2');
      expect(function.insert(MathFunction.cos).text, 'cos(30) + 2');
    });

    test('les zéros de tête laissés là disparaissent ensuite', () {
      final entry = type('1005').moveCaret(1).erase();
      expect(entry.moveCaret(3).type('+').text, '5 +');
      expect(entry.answer(Decimal.fromInt(5)).text, '5');
    });

    test('à droite du curseur, les zéros attendent un chiffre', () {
      final entry = type('1005*3').moveCaret(1).erase();
      expect(entry.type('(2').text, '(2005 × 3)');
    });
  });

  group('opérateurs', () {
    test('un opérateur remplace le précédent', () {
      expect(type('5+*').text, '5 ×');
      expect(type('5+-').text, '5 −');
      expect(type('5*-+3').text, '5 + 3');
    });

    test('le signe moins peut suivre ×, ÷, ^, ( et le début', () {
      expect(type('5*-3').text, '5 × −3');
      expect(type('2^-3').text, '2^−3');
      expect(type('(-3').text, '(−3)');
      expect(type('-3').text, '−3');
      expect(type('--3').text, '−3');
    });

    test('un opérateur sans opérande à gauche est ignoré', () {
      expect(type('+').isEmpty, isTrue);
      expect(type('(*').tokens, [Punctuation.open]);
      expect(type('-+').tokens, [Operator.minus]);
      expect(type('²').isEmpty, isTrue);
      expect(type('5+²').text, '5 +');
    });

    test('un pourcentage ne se répète pas', () {
      expect(type('50%%').text, '50%');
    });
  });

  group('parenthèses', () {
    test('on ouvre après un nombre : multiplication implicite', () {
      expect(type('2(3').text, '2(3)');
    });

    test('on ne ferme que ce qui est ouvert et rempli', () {
      expect(type('2)').text, '2');
      expect(type('()').tokens, [Punctuation.open]);
      expect(type('(2+)').tokens.last, Operator.plus);
      expect(type('(2))').text, '(2)');
      expect(type('s3)').text, 'sin(3)');
    });

    test('fermer plus tôt retire la fermante devenue de trop', () {
      final entry = type('(2+3)').moveCaret(2).type(')');
      expect(entry.text, '(2) + 3');
      expect(entry.erase().text, '(2 + 3)');
    });

    test('une fermante sans ouvrante embrasse ce qui la précède', () {
      final entry = type('5+(2+3)*4').moveCaret(3).erase();
      expect(entry.text, '(5 + 2 + 3) × 4');
      expect(entry.moveCaret(5).type(')').text, '(5 + 2 + 3) × 4');
    });

    test('après une fermante orpheline, on peut encore ouvrir et fermer', () {
      final entry = type('(2)').moveCaret(1).erase().moveCaret(2);
      expect(entry.type('*(3)').text, '(2) × (3)');
      expect(entry.type('*(3)+1').text, '(2) × (3) + 1');
    });
  });

  group('exposant de dix', () {
    test('sans nombre devant, il part de 1', () {
      expect(type('E5').text, '1E5');
      expect(type('E5').erase().erase().isEmpty, isTrue);
    });

    test('un seul par nombre', () => expect(type('2E3E4').text, '2E34'));

    test('après un autre opérande, il le multiplie', () {
      expect(type('πE5').text, 'π × 10^5');
      expect(type('(2+3)E4').text, '(2 + 3) × 10^4');
    });
  });

  group('au milieu de l’expression', () {
    test('insère à la place du curseur', () {
      final entry = type('13').moveCaret(1).type('2');
      expect(entry.text, '123');
      expect(entry.caret, 2);
    });

    test('un zéro inutile devant un nombre ne change rien', () {
      final entry = type('5').moveCaret(0);
      expect(entry.type('0'), same(entry));
    });

    test('le curseur reste dans l’expression', () {
      expect(type('12').moveCaret(9).caret, 2);
      expect(type('12').moveCaret(-3).caret, 0);
    });

    test('coller insère au curseur, puis s’efface élément par élément', () {
      final pasted = type('1+').insertAll(readText('2,5')!);
      expect(pasted.text, '1 + 2,5');
      expect(pasted.erase().text, '1 + 2,');
    });

    test('un montant collé garde son signe seulement s’il s’ajoute', () {
      final credit = readText('+12,50 €')!;
      expect(const Entry.empty().insertAll(credit).text, '12,50');
      expect(type('100+').insertAll(credit).text, '100 + 12,50');
      expect(type('100').insertAll(credit).text, '100 + 12,50');
    });
  });

  group('après « = »', () {
    Entry answered(String keys, int result) =>
        type(keys).answer(Decimal.fromInt(result));

    test('un chiffre démarre un nouveau calcul', () {
      final answer = answered('5+3', 8);
      final entry = answer.type('5');
      expect(entry.text, '5');
      expect(entry.isAnswered, isFalse);
      expect(entry.erase(), same(answer));
    });

    test('une touche sans effet laisse le résultat', () {
      final answer = answered('2*(3+4', 14);
      expect(answer.type(')'), same(answer));
    });

    test('un exposant de dix multiplie le résultat', () {
      final answer = answered('5+1', 6);
      expect(answer.type('E3').text, '6 × 10^3');
      expect(answer.type('E').erase(), same(answer));
    });

    test('un opérateur repart du résultat', () {
      expect(answered('5+3', 8).type('*2').text, '8 × 2');
      expect(answered('5+3', 8).type('²').text, '8²');
    });

    test('un résultat négatif se met au carré en entier', () {
      expect(answered('3-8', -5).type('²').text, '(−5)²');
    });

    test('une fonction ou une racine démarre un nouveau calcul', () {
      expect(answered('5+3', 8).type('√9').text, '√9');
      expect(answered('5+3', 8).type('s').text, 'sin()');
    });

    test('effacer rend l’expression, telle qu’elle était', () {
      final before = type('5+3');
      final after = before.answer(Decimal.fromInt(8));
      expect(after.erase(), same(before));
      expect(after.type('*').erase(), same(after));
    });

    test('déplacer le curseur rouvre l’expression', () {
      final entry = answered('5+3', 8).moveCaret(1);
      expect(entry.isAnswered, isFalse);
      expect(entry.type('0').text, '50 + 3');
    });

    test('coller démarre un nouveau calcul', () {
      expect(answered('5+3', 8).insertAll(readText('7')!).text, '7');
    });
  });

  group('reprise après une fermeture par Android', () {
    test('rend les éléments et le curseur tels quels', () {
      for (final entry in [
        const Entry.empty(),
        type('12*3').moveCaret(2),
        type('2+3').moveCaret(1).erase(),
        type('1005*3').moveCaret(1).erase(),
      ]) {
        final resumed = Entry.decode(entry.encode());
        expect(resumed.tokens, entry.tokens);
        expect(resumed.caret, entry.caret);
        expect(resumed.isAnswered, isFalse);
      }
    });

    test('ignore une saisie dont un élément est inconnu', () {
      expect(Entry.decode([null, 2, '1', 'zut']).isEmpty, isTrue);
    });

    test('rend un résultat, et l’expression d’où il vient', () {
      final answered = type('2+3').answer(Decimal.fromInt(5));
      final resumed = Entry.decode(answered.encode());
      expect(resumed.result, Decimal.fromInt(5));
      expect(resumed.text, '2 + 3');
      expect(resumed.erase().text, '2 + 3');
      expect(resumed.erase().isAnswered, isFalse);
    });
  });

  test('sait si un opérande est attendu au curseur', () {
    expect(const Entry.empty().awaitsOperand, isTrue);
    expect(type('5+').awaitsOperand, isTrue);
    expect(type('5+(').awaitsOperand, isTrue);
    expect(type('5').awaitsOperand, isFalse);
    expect(type('5+3').answer(Decimal.one).awaitsOperand, isFalse);
  });
}
