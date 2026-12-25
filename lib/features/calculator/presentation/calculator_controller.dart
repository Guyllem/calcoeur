import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/calculator_storage.dart';
import '../domain/angle_unit.dart';
import '../domain/calc_error.dart';
import '../domain/calculation.dart';
import '../domain/decimal.dart';
import '../domain/entry.dart';
import '../domain/evaluator.dart';
import '../domain/expression_parser.dart';
import '../domain/expression_text.dart';
import '../domain/node.dart';
import '../domain/number_text.dart';
import '../domain/token.dart';

/// Tout ce qu'un appui peut changer, pour savoir le défaire.
typedef _Snapshot = ({
  Entry entry,
  Decimal? memory,
  Decimal? lastAnswer,
  List<Calculation> history,
});

/// Relie les touches à la saisie, au calcul et à ce qui est retenu.
///
/// Il notifie à chaque changement de la saisie. L'unité d'angle, la mémoire et
/// l'historique se suivent séparément : un appui ne réveille que l'affichage.
class CalculatorController extends ChangeNotifier {
  CalculatorController(this._storage);

  static const historyLimit = 100;

  final CalculatorStorage _storage;

  final angleUnit = ValueNotifier(AngleUnit.degrees);
  final memory = ValueNotifier<Decimal?>(null);
  final lastAnswer = ValueNotifier<Decimal?>(null);

  /// Les calculs terminés, du plus récent au plus ancien.
  final history = ValueNotifier<List<Calculation>>(const []);

  Entry _entry = const Entry.empty();
  late _Snapshot _beforePress = _snapshot(_entry);
  Node _expression = const MissingNode(0);
  Outcome? _outcome;
  Failure? _failure;

  Entry get entry => _entry;

  /// L'expression saisie, sous forme d'arbre.
  Node get expression => _expression;

  /// L'erreur à montrer, une fois « = » pressé.
  Failure? get failure => _failure;

  /// Le résultat en direct, ou `null` s'il n'apprendrait rien.
  Decimal? get preview => switch (_outcome) {
    Success(:final value) when !_entry.isAnswered && !_isPlainNumber => value,
    _ => null,
  };

  bool get _isPlainNumber => switch (_expression) {
    NumberNode() || ValueNode() => true,
    NegationNode(:final operand) => operand is NumberNode,
    _ => false,
  };

  /// Retrouve ce qui a été retenu au lancement précédent.
  Future<void> restore() async {
    final saved = await _storage.load();
    angleUnit.value = saved.angleUnit ?? angleUnit.value;
    memory.value ??= saved.memory;
    history.value = [...history.value, ...saved.history];
    lastAnswer.value ??= saved.history.firstOrNull?.result;
    _beforePress = _snapshot(_beforePress.entry);
    _show(_entry);
  }

  void press(Token token) => _edit(_entry.insert(token));

  void erase() => _edit(_entry.erase());

  void clear() => _edit(const Entry.empty());

  void moveCaret(int position) => _edit(_entry.moveCaret(position));

  /// Vrai si un appui long peut continuer d'effacer sans rouvrir un résultat.
  bool get canKeepErasing => !_entry.isEmpty && !_entry.isAnswered;

  /// Défait le dernier appui, que le système a repris pour un de ses gestes.
  void cancelPress() {
    final (:entry, :memory, :lastAnswer, :history) = _beforePress;
    if (memory != this.memory.value) _setMemory(memory);
    if (history != this.history.value) _setHistory(history);
    this.lastAnswer.value = lastAnswer;
    _show(entry);
  }

  /// Termine le calcul. En cas d'erreur, la saisie reste intacte.
  void evaluate() {
    _beforePress = _snapshot(_entry);
    if (_entry.isEmpty || _entry.isAnswered) return;
    switch (_outcome!) {
      case final Failure failure:
        _failure = failure;
        notifyListeners();
      case Success(:final value):
        if (!_isPlainNumber) _remember(value);
        lastAnswer.value = value;
        _show(_entry.answer(value));
    }
  }

  void insertAnswer() => _insertValue(lastAnswer.value);

  void recallMemory() => _insertValue(memory.value);

  void clearMemory() {
    _beforePress = _snapshot(_entry);
    _setMemory(null);
  }

  void addToMemory() => _accumulate((total, value) => total + value);

  void subtractFromMemory() => _accumulate((total, value) => total - value);

  void toggleAngleUnit() {
    _setAngleUnit(
      angleUnit.value == AngleUnit.degrees
          ? AngleUnit.radians
          : AngleUnit.degrees,
    );
    final isOutdated = _entry.isAnswered && _entry.tokens.any(isAngleFunction);
    _show(isOutdated ? _entry.erase() : _entry);
  }

  /// Reprend un calcul de l'historique : son résultat si un nombre est attendu,
  /// sinon l'expression entière, avec son unité d'angle.
  void reuse(Calculation calculation) {
    if (_entry.awaitsOperand && !_entry.isEmpty) {
      return press(ValueToken(calculation.result));
    }
    if (calculation.usesAngles) _setAngleUnit(calculation.angleUnit);
    _edit(const Entry.empty().insertAll(calculation.tokens));
  }

  void clearHistory() => _setHistory(const []);

  void restoreHistory(List<Calculation> calculations) =>
      _setHistory(calculations);

  /// Ce que copie la personne : le résultat, sinon l'expression.
  String copy() => switch (_entry.result) {
    final result? => NumberText.of(result).plain,
    null => writeText(_expression),
  };

  /// Colle un calcul au curseur, ou rend `false` si le texte n'en est pas un.
  bool paste(String text) {
    final tokens = readText(text);
    if (tokens == null) return false;
    _edit(_entry.insertAll(tokens));
    return true;
  }

  _Snapshot _snapshot(Entry entry) => (
    entry: entry,
    memory: memory.value,
    lastAnswer: lastAnswer.value,
    history: history.value,
  );

  void _edit(Entry next) {
    _beforePress = _snapshot(_entry);
    _show(next);
  }

  void _show(Entry next) {
    _entry = next;
    _failure = null;
    _expression = parseExpression(next.tokens);
    _outcome = next.isEmpty
        ? null
        : Evaluator(angleUnit.value).run(_expression);
    notifyListeners();
  }

  void _insertValue(Decimal? value) {
    if (value != null) press(ValueToken(value));
  }

  void _accumulate(Decimal Function(Decimal total, Decimal value) combine) {
    evaluate();
    final value = _entry.result;
    if (value == null) return;
    try {
      _setMemory(combine(memory.value ?? Decimal.zero, value));
    } on CalcError catch (error) {
      _failure = Failure(error, 0, 0);
      notifyListeners();
    }
  }

  void _setAngleUnit(AngleUnit unit) {
    angleUnit.value = unit;
    unawaited(_storage.saveAngleUnit(unit));
  }

  void _setMemory(Decimal? value) {
    memory.value = value;
    unawaited(_storage.saveMemory(value));
  }

  void _remember(Decimal result) => _setHistory([
    Calculation(_entry.tokens, result, angleUnit.value),
    ...history.value.take(historyLimit - 1),
  ]);

  void _setHistory(List<Calculation> calculations) {
    history.value = calculations;
    unawaited(_storage.saveHistory(calculations));
  }

  @override
  void dispose() {
    angleUnit.dispose();
    memory.dispose();
    lastAnswer.dispose();
    history.dispose();
    super.dispose();
  }
}
