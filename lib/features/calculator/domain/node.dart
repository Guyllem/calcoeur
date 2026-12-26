import '../../../core/numbers/decimal.dart';
import 'number_text.dart';
import 'token.dart';

/// L'arbre d'une expression. Il sert au calcul comme à la mise en page.
///
/// Chaque nœud couvre les éléments de [start] inclus à [end] exclu.
sealed class Node {
  const Node(this.start, this.end);

  final int start;
  final int end;

  /// Vrai si l'écriture du nœud commence par un nombre.
  ///
  /// Une multiplication implicite doit alors montrer son « × » : sans lui,
  /// « 2 » suivi de « 10³ » se lirait « 210³ ».
  bool get startsWithNumber => switch (this) {
    NumberNode() || ValueNode() => true,
    ExponentialNode(:final base) => base != 'e',
    PowerNode(base: final first) ||
    PostfixNode(operand: final first) ||
    BinaryNode(left: final first) ||
    RootNode(index: final first?) => first.startsWithNumber,
    _ => false,
  };

  /// Vrai pour un nombre dont la suite semblerait ne prendre que la fin : sans
  /// parenthèses, « −5 » au carré se lirait −(5²), et « 2×10³ » 2×(10³)².
  bool get isCompound => switch (this) {
    ValueNode(:final value) =>
      value.isNegative || NumberText.of(value).isScientific,
    NumberNode(:final source) => source.contains('e'),
    _ => false,
  };
}

/// Un opérande attendu, pas encore saisi.
final class MissingNode extends Node {
  const MissingNode(int position) : super(position, position);
}

/// Un nombre saisi chiffre par chiffre, écrit dans [source] en notation machine.
final class NumberNode extends Node {
  const NumberNode(super.start, super.end, this.source);

  final String source;
}

/// Un nombre déjà calculé.
final class ValueNode extends Node {
  const ValueNode(super.start, super.end, this.value);

  final Decimal value;
}

/// Une constante.
final class ConstantNode extends Node {
  const ConstantNode(super.start, super.end, this.constant);

  final Constant constant;
}

/// L'opposé de [operand].
final class NegationNode extends Node {
  const NegationNode(super.start, super.end, this.operand);

  final Node operand;
}

/// Une opération entre [left] et [right].
///
/// Une multiplication est [implicit] quand aucun « × » n'a été saisi : `2π`.
final class BinaryNode extends Node {
  const BinaryNode(
    super.start,
    super.end,
    this.operator,
    this.left,
    this.right, {
    this.implicit = false,
  });

  final Operator operator;
  final Node left;
  final Node right;
  final bool implicit;

  /// L'erreur à lever pour un opérateur qui n'a rien à faire ici : la puissance
  /// et la racine ont leur propre nœud.
  Error get misplacedOperator => StateError('${operator.name} a son nœud.');
}

/// Une puissance saisie avec `xʸ`.
final class PowerNode extends Node {
  const PowerNode(super.start, super.end, this.base, this.exponent);

  final Node base;
  final Node exponent;
}

/// Une puissance dont la base fait partie de la touche : `eˣ` ou `10ˣ`.
final class ExponentialNode extends Node {
  const ExponentialNode(super.start, super.end, this.prefix, this.exponent);

  final Prefix prefix;
  final Node exponent;

  /// La base, comme elle s'écrit et se dit.
  String get base => switch (prefix) {
    Prefix.exponential => 'e',
    Prefix.powerOfTen => '10',
    Prefix.squareRoot ||
    Prefix.cubeRoot => throw StateError('${prefix.name} est une racine.'),
  };
}

/// Un carré, un inverse, une factorielle ou un pourcentage.
final class PostfixNode extends Node {
  const PostfixNode(super.start, super.end, this.postfix, this.operand);

  final Postfix postfix;
  final Node operand;
}

/// Une racine : carrée, cubique, ou n-ième si [index] est renseigné.
final class RootNode extends Node {
  const RootNode(
    super.start,
    super.end,
    this.radicand, {
    this.index,
    this.cubic = false,
  });

  final Node radicand;
  final Node? index;
  final bool cubic;
}

/// Une fonction appliquée à [argument]. [closed] dit si « ) » a été saisie.
final class CallNode extends Node {
  const CallNode(
    super.start,
    super.end,
    this.function,
    this.argument, {
    required this.closed,
  });

  final MathFunction function;
  final Node argument;
  final bool closed;
}

/// Une expression entre parenthèses. [opened] et [closed] disent si « ( » et
/// « ) » ont été saisies.
final class GroupNode extends Node {
  const GroupNode(
    super.start,
    super.end,
    this.content, {
    this.opened = true,
    this.closed = true,
  });

  final Node content;
  final bool opened;
  final bool closed;
}
