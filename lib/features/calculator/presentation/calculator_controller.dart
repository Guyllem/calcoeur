import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import '../data/calculator_storage.dart';
import '../domain/angle_unit.dart';
import '../domain/calculation.dart';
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
  AngleUnit angleUnit,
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

  /// Le plus long calcul que l'on peut coller, en éléments. L'analyse étant
  /// récursive, un texte démesuré ferait déborder la pile.
  static const _pasteLimit = 1000;

  /// Le nombre d'appuis que l'on sait défaire : un par doigt.
  static const _fingers = 10;

  final CalculatorStorage _storage;

  final angleUnit = ValueNotifier(AngleUnit.degrees);
  final memory = ValueNotifier<Decimal?>(null);
  final lastAnswer = ValueNotifier<Decimal?>(null);

  /// Les calculs terminés, du plus récent au plus ancien.
  final history = ValueNotifier<List<Calculation>>(const []);

  /// L'historique que la personne vient d'effacer, jusqu'au calcul suivant.
  List<Calculation>? _erased;

  /// L'unité d'angle de chaque calcul inachevé qu'une reprise a remplacé, tant
  /// que la personne n'en choisit pas une autre.
  final _replacedUnits = Map<Entry, AngleUnit>.identity();

  Entry _entry = const Entry.empty();
  final _undos = <_Snapshot>[];

  /// Vrai dès le premier appui.
  bool _isTouched = false;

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

  /// Retrouve ce qui a été retenu au lancement précédent, sans rien reprendre
  /// à qui a déjà commencé à s'en servir.
  Future<void> restore() async {
    final unit = angleUnit.value;
    final saved = await _storage.load();
    if (angleUnit.value == unit) angleUnit.value = saved.angleUnit ?? unit;
    memory.value ??= saved.memory;
    lastAnswer.value ??= saved.history.firstOrNull?.result;
    if (history.value.isEmpty) {
      history.value = saved.history;
    } else {
      _setHistory(
        [...history.value, ...saved.history].take(historyLimit).toList(),
      );
    }
    _undos.clear();
    _show(_entry);
  }

  /// Reprend la saisie là où elle en était, si aucun appui ne l'a devancée.
  void resume(Entry entry) {
    if (_isTouched) return;
    lastAnswer.value = entry.result ?? lastAnswer.value;
    _show(entry);
  }

  void press(Token token) => _edit(_entry.insert(token));

  void erase() {
    _mark();
    final next = _entry.erase();
    if (_replacedUnits[next] case final unit?) _setAngleUnit(unit);
    _show(next);
  }

  void clear() => _edit(const Entry.empty());

  void moveCaret(int position) => _edit(_entry.moveCaret(position));

  /// Vrai si un appui long peut continuer d'effacer sans rouvrir un résultat.
  bool get canKeepErasing => _entry.caret > 0 && !_entry.isAnswered;

  /// Défait un appui que le système a repris pour un de ses gestes. S'il prend
  /// plusieurs doigts, il le demande pour chacun.
  void cancelPress() {
    if (_undos.isEmpty) return;
    final (:entry, :angleUnit, :memory, :lastAnswer, :history) = _undos
        .removeLast();
    if (angleUnit != this.angleUnit.value) _setAngleUnit(angleUnit);
    if (memory != this.memory.value) _setMemory(memory);
    if (history != this.history.value) _setHistory(history);
    this.lastAnswer.value = lastAnswer;
    _show(entry);
  }

  /// Termine le calcul. En cas d'erreur, la saisie reste intacte.
  void evaluate() {
    _mark();
    if (_entry.isEmpty || _entry.isAnswered) return;
    switch (_outcome!) {
      case final Failure failure:
        _failure = failure;
        notifyListeners();
      case Success(:final value):
        final answered = _entry.answer(value);
        if (!_isPlainNumber) _remember(answered.tokens, value);
        lastAnswer.value = value;
        _show(answered);
    }
  }

  void insertAnswer() => _insertValue(lastAnswer.value);

  void recallMemory() => _insertValue(memory.value);

  void clearMemory() {
    _mark();
    _setMemory(null);
  }

  void addToMemory() => _accumulate((total, value) => total + value);

  void subtractFromMemory() => _accumulate((total, value) => total - value);

  void toggleAngleUnit() {
    _replacedUnits.clear();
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
    if (!_entry.isEmpty) _replacedUnits[_entry] = angleUnit.value;
    if (calculation.usesAngles) _setAngleUnit(calculation.angleUnit);
    _edit(_entry.replaceWith(calculation.tokens));
  }

  /// Vrai si l'historique vient d'être effacé.
  bool get canRestoreHistory => _erased != null;

  void clearHistory() {
    _erased = history.value;
    _setHistory(const []);
  }

  void restoreHistory() {
    _setHistory(_erased ?? history.value);
    _erased = null;
  }

  /// Ce que copie la personne : le résultat, sinon l'expression.
  String copy() => switch (_entry.result) {
    final result? => NumberText.of(result).plain,
    null => writeText(_expression),
  };

  /// Colle un calcul au curseur, ou rend `false` si le texte n'en est pas un ou
  /// s'il est trop long.
  bool paste(String text) {
    final tokens = readText(text);
    if (tokens == null) return false;
    if (_entry.tokens.length + tokens.length > _pasteLimit) return false;
    _edit(_entry.insertAll(tokens));
    return true;
  }

  /// Retient l'état d'avant un appui.
  void _mark() {
    _isTouched = true;
    if (_undos.length == _fingers) _undos.removeAt(0);
    _undos.add((
      entry: _entry,
      angleUnit: angleUnit.value,
      memory: memory.value,
      lastAnswer: lastAnswer.value,
      history: history.value,
    ));
  }

  void _edit(Entry next) {
    _mark();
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

  void _remember(List<Token> tokens, Decimal result) {
    _erased = null;
    _setHistory([
      Calculation(tokens, result, angleUnit.value),
      ...history.value.take(historyLimit - 1),
    ]);
  }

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
