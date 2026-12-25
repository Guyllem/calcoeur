import 'dart:async';

import 'package:flutter/material.dart';

import 'core/french_localizations.dart';
import 'core/theme/velvet.dart';
import 'features/calculator/data/calculator_storage.dart';
import 'features/calculator/presentation/calculator_controller.dart';
import 'features/calculator/presentation/calculator_screen.dart';
import 'features/calculator/presentation/restorable_tokens.dart';
import 'features/calculator/presentation/widgets/history_sheet.dart';
import 'features/surprises/data/surprise_repository.dart';
import 'features/surprises/presentation/secret_note.dart';
import 'features/surprises/presentation/surprise_controller.dart';
import 'features/surprises/presentation/surprise_key.dart';

/// L'app : elle assemble la calculatrice et les surprises.
class CalcoeurApp extends StatelessWidget {
  const CalcoeurApp({super.key, this.storage, this.surprises});

  /// Le stockage et les contenus, remplaçables dans les tests.
  final CalculatorStorage? storage;
  final SurpriseRepository? surprises;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    restorationScopeId: 'app',
    color: Velvet.night,
    supportedLocales: const [FrenchLocalizations.locale],
    localizationsDelegates: FrenchLocalizations.delegates,
    theme: ThemeData(
      brightness: Brightness.dark,
      fontFamily: Velvet.fontFamily,
      colorScheme: const ColorScheme.dark(
        surface: Velvet.panel,
        surfaceContainer: Velvet.plum,
        onSurface: Velvet.ink,
        primary: Velvet.lilac,
        onPrimary: Velvet.night,
      ),
    ),
    home: _Home(
      storage: storage ?? CalculatorStorage(),
      surprises: surprises ?? SurpriseRepository(),
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({required this.storage, required this.surprises});

  final CalculatorStorage storage;
  final SurpriseRepository surprises;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> with RestorationMixin {
  late final _calculator = CalculatorController(widget.storage);
  late final _surprises = SurpriseController(widget.surprises);
  final _typed = RestorableTokens();

  @override
  String get restorationId => 'calculatrice';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_typed, 'saisie');
    _calculator.resume(_typed.value);
  }

  @override
  void initState() {
    super.initState();
    _calculator.addListener(() => _typed.value = _calculator.entry.tokens);
    unawaited(_calculator.restore());
    // Les contenus personnels attendent que la calculatrice soit à l'écran.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_surprises.warmUp()),
    );
  }

  @override
  void dispose() {
    _typed.dispose();
    _calculator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CalculatorScreen(
    controller: _calculator,
    heart: SurpriseKey(_surprises),
    note: ListenableBuilder(
      listenable: _calculator,
      builder: (context, _) => SecretNote(
        _surprises.secretFor(_calculator.entry.result),
        controller: _surprises,
      ),
    ),
    onOpenHistory: () => unawaited(showHistory(context, _calculator)),
  );
}
