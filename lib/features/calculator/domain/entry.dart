import '../../../core/numbers/decimal.dart';
import 'token.dart';

/// La saisie en cours : des éléments, un curseur, et un résultat après « = ».
///
/// Elle est immuable. Chaque appui crée un état relié au précédent, que [erase]
/// rend tel quel : un effacement annule donc exactement un appui.
final class Entry {
  const Entry.empty() : this._(const [], 0);

  const Entry._(this.tokens, this.caret, {this.result, this._previous});

  /// Relit une saisie écrite par [encode], ou rien si un élément est inconnu.
  factory Entry.decode(List<Object?> data) {
    final [result as String?, caret as int, ...ids] = data;
    final tokens = [for (final id in ids) ?decodeToken(id! as String)];
    if (tokens.length < ids.length) return const Entry.empty();
    final entry = Entry._(List.unmodifiable(tokens), caret);
    return result == null ? entry : entry.answer(Decimal.tryParse(result)!);
  }

  final List<Token> tokens;

  /// La place du curseur : entre `tokens[caret - 1]` et `tokens[caret]`.
  final int caret;

  /// Le résultat affiché, ou `null` tant que l'expression est en cours.
  final Decimal? result;

  final Entry? _previous;

  bool get isEmpty => tokens.isEmpty;

  bool get isAnswered => result != null;

  /// Vrai si la suite logique est un nombre : au début ou après un opérateur.
  bool get awaitsOperand => !isAnswered && !(_before?.endsOperand ?? false);

  Token? get _before => caret == 0 ? null : tokens[caret - 1];

  /// Ajoute un élément au curseur, ou rend le même état s'il n'a rien à y faire.
  ///
  /// Après un résultat, un opérateur repart de ce résultat et tout le reste
  /// commence un nouveau calcul.
  Entry insert(Token token) {
    final answer = result;
    if (answer == null) return _insert(token);

    final continues =
        token is Postfix ||
        token == Punctuation.exponent ||
        token is Operator && token != Operator.nthRoot;
    final start = continues
        ? Entry._([ValueToken(answer)], 1)
        : const Entry.empty();
    final next = start._insert(token);
    return identical(next, start)
        ? this
        : Entry._(next.tokens, next.caret, previous: this);
  }

  /// Annule le dernier appui ou, si le curseur a été déplacé depuis, retire
  /// l'élément à sa gauche.
  Entry erase() {
    if (_previous case final previous?) return previous;
    if (caret == 0) return this;
    return Entry._(
      List.unmodifiable([...tokens.take(caret - 1), ...tokens.skip(caret)]),
      caret - 1,
    );
  }

  /// Déplace le curseur, ce qui rouvre une expression déjà calculée.
  Entry moveCaret(int position) {
    final target = position.clamp(0, tokens.length);
    if (target == caret && !isAnswered) return this;
    return Entry._(tokens, target);
  }

  /// Insère d'un coup plusieurs éléments, collés ou repris de l'historique.
  ///
  /// Le « + » d'un montant comme « +12,50 » ne reste que s'il s'ajoute à quelque
  /// chose.
  Entry insertAll(List<Token> added) {
    if (isAnswered) return const Entry.empty().insertAll(added);
    if (awaitsOperand && added.firstOrNull == Operator.plus) {
      return insertAll(added.sublist(1));
    }
    final (kept, position) = _tidy([
      ...tokens.take(caret),
      ...added,
      ...tokens.skip(caret),
    ], caret + added.length);
    return Entry._(kept, position);
  }

  /// Fait place à [tokens], un calcul repris de l'historique.
  ///
  /// Un effacement rend le calcul inachevé qu'il remplace. Un résultat, lui, est
  /// déjà dans l'historique.
  Entry replaceWith(List<Token> tokens) {
    final next = const Entry.empty().insertAll(tokens);
    return isEmpty || isAnswered
        ? next
        : Entry._(next.tokens, next.caret, previous: this);
  }

  /// Écrit la saisie telle quelle, curseur et résultat compris.
  List<Object?> encode() => [
    result?.toString(),
    caret,
    for (final token in tokens) encodeToken(token),
  ];

  /// Affiche [value] comme résultat de l'expression.
  Entry answer(Decimal value) {
    final (kept, _) = _tidy(tokens, tokens.length);
    final solved = _sameAs(kept) ? tokens : kept;
    return Entry._(solved, solved.length, result: value, previous: this);
  }

  Entry _insert(Token token) {
    final followsOperand = _before?.endsOperand ?? false;
    switch (token) {
      case Punctuation.comma:
        return _acceptsComma ? _put([token]) : this;
      case Punctuation.exponent:
        return _putExponent();
      case Punctuation.close:
        return followsOperand && _hasOpenParenthesis ? _close() : this;
      case Postfix():
        final repeatsPercent = token == Postfix.percent && token == _before;
        return followsOperand && !repeatsPercent ? _put([token]) : this;
      case Operator.minus when !followsOperand:
        if (_before == Operator.minus) return this;
        return _acceptsSign ? _put([token]) : _replaceOperator(token);
      case Operator() when token != Operator.nthRoot && !followsOperand:
        return _replaceOperator(token);
      default:
        return _put([token]);
    }
  }

  /// Vrai si un signe moins peut précéder l'opérande attendu au curseur.
  bool get _acceptsSign => switch (_before) {
    Operator.plus || Operator.combinations || Operator.permutations => false,
    _ => true,
  };

  bool get _hasOpenParenthesis {
    var depth = 0;
    for (final token in tokens.take(caret)) {
      if (_opens(token)) depth++;
      if (token == Punctuation.close && depth > 0) depth--;
    }
    return depth > 0;
  }

  /// Ferme au curseur. La fermante qui jouait ce rôle plus loin s'en va.
  Entry _close() {
    var depth = 1;
    var replaced = caret;
    while (replaced < tokens.length && depth > 0) {
      final token = tokens[replaced++];
      if (_opens(token)) depth++;
      if (token == Punctuation.close) depth--;
    }
    return Entry._(
      List.unmodifiable([
        ...tokens.take(caret),
        Punctuation.close,
        ...tokens.sublist(caret, depth == 0 ? replaced - 1 : replaced),
        ...tokens.skip(replaced),
      ]),
      caret + 1,
      previous: this,
    );
  }

  static bool _opens(Token token) =>
      token == Punctuation.open || token is MathFunction;

  bool get _acceptsComma {
    final (before, after) = _number;
    return !before.contains(Punctuation.comma) &&
        !before.contains(Punctuation.exponent) &&
        !after
            .takeWhile((token) => token != Punctuation.exponent)
            .contains(Punctuation.comma);
  }

  /// Place « ×10 puissance » : dans le nombre au curseur, sinon après l'opérande
  /// qu'il multiplie, sinon après un 1.
  Entry _putExponent() {
    final (before, after) = _number;
    if (before.contains(Punctuation.exponent) ||
        after.contains(Punctuation.exponent) ||
        after.contains(Punctuation.comma)) {
      return this;
    }
    if (before.isEmpty && (_before?.endsOperand ?? false)) {
      return _put(const [Operator.times, Prefix.powerOfTen]);
    }
    return _put([
      if (!before.any((token) => token is DigitToken)) const DigitToken(1),
      Punctuation.exponent,
    ]);
  }

  /// Le nombre où se trouve le curseur : ce qui est avant, ce qui est après.
  (List<Token>, List<Token>) get _number {
    bool belongs(int index) {
      final token = tokens[index];
      return token is DigitToken ||
          token == Punctuation.comma ||
          token == Punctuation.exponent ||
          token == Operator.minus &&
              index > 0 &&
              tokens[index - 1] == Punctuation.exponent;
    }

    var start = caret;
    while (start > 0 && belongs(start - 1)) {
      start--;
    }
    var end = caret;
    while (end < tokens.length && belongs(end)) {
      end++;
    }
    return (tokens.sublist(start, caret), tokens.sublist(caret, end));
  }

  /// Change d'avis : [operator] prend la place des opérateurs déjà saisis.
  Entry _replaceOperator(Token operator) {
    var start = caret;
    while (start > 0 && tokens[start - 1] is Operator) {
      start--;
    }
    if (start == caret || start == 0 || !tokens[start - 1].endsOperand) {
      return this;
    }
    return _put([operator], replacing: caret - start);
  }

  Entry _put(List<Token> added, {int replacing = 0}) {
    final start = caret - replacing;
    final (next, position) = _tidy([
      ...tokens.take(start),
      ...added,
      ...tokens.skip(caret),
    ], start + added.length);
    return _sameAs(next) ? this : Entry._(next, position, previous: this);
  }

  bool _sameAs(List<Token> other) {
    if (other.length != tokens.length) return false;
    for (var i = 0; i < tokens.length; i++) {
      if (other[i] != tokens[i]) return false;
    }
    return true;
  }

  /// Retire les zéros inutiles (« 007 ») à gauche du curseur. Ceux de droite
  /// attendent peut-être le chiffre qui leur donnera un sens.
  static (List<Token>, int) _tidy(List<Token> source, int caret) {
    final kept = <Token>[];
    var position = caret;
    for (final (index, token) in source.indexed) {
      final last = kept.lastOrNull;
      final isUseless =
          index < caret &&
          token == const DigitToken(0) &&
          last is! DigitToken &&
          last != Punctuation.comma &&
          source.elementAtOrNull(index + 1) is DigitToken;
      isUseless ? position-- : kept.add(token);
    }
    return (List.unmodifiable(kept), position);
  }
}
