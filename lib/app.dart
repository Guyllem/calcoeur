import 'dart:async';

import 'package:flutter/material.dart';

import 'core/french_localizations.dart';
import 'core/theme/velvet.dart';
import 'core/widgets/key_style_scope.dart';
import 'features/calculator/data/calculator_storage.dart';
import 'features/calculator/data/entry_keeper.dart';
import 'features/calculator/domain/calculator_setup.dart';
import 'features/calculator/presentation/calculator_controller.dart';
import 'features/calculator/presentation/calculator_screen.dart';
import 'features/calculator/presentation/widgets/history_sheet.dart';
import 'features/surprises/data/surprise_repository.dart';
import 'features/surprises/presentation/secret_note.dart';
import 'features/surprises/presentation/surprise_controller.dart';
import 'features/surprises/presentation/surprise_key.dart';

/// L'app : elle assemble la calculatrice et les surprises.
class CalcoeurApp extends StatelessWidget {
  const CalcoeurApp({
    super.key,
    this.setup = const CalculatorSetup(),
    this.storage,
    this.surprises,
  });

  /// Le style des touches et le contenu du volet scientifique.
  final CalculatorSetup setup;

  /// Le stockage et les contenus, remplaçables dans les tests.
  final CalculatorStorage? storage;
  final SurpriseRepository? surprises;

  @override
  Widget build(BuildContext context) => KeyStyleScope(
    style: setup.style,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      color: Velvet.night,
      supportedLocales: const [FrenchLocalizations.locale],
      localizationsDelegates: FrenchLocalizations.delegates,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: Velvet.fontFamily,
        colorScheme: const ColorScheme.dark(
          surface: Velvet.panel,
          onSurface: Velvet.ink,
          primary: Velvet.lilac,
          onPrimary: Velvet.night,
        ),
      ),
      home: _Home(
        setup: setup,
        storage: storage ?? CalculatorStorage(),
        surprises: surprises ?? SurpriseRepository(),
      ),
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({
    required this.setup,
    required this.storage,
    required this.surprises,
  });

  final CalculatorSetup setup;
  final CalculatorStorage storage;
  final SurpriseRepository surprises;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  late final _calculator = CalculatorController(widget.storage);
  late final _surprises = SurpriseController(widget.surprises);
  final _keeper = EntryKeeper();

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
    // Les contenus personnels attendent que la calculatrice soit à l'écran.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_warmUp()));
  }

  /// Lit les contenus personnels, puis regarde si le résultat déjà affiché cache
  /// un message.
  Future<void> _warmUp() async {
    await _surprises.warmUp();
    if (mounted) setState(() {});
  }

  /// Retrouve ce que la calculatrice a retenu, puis la saisie si Android avait
  /// fermé l'app. Rien n'attend : on peut déjà calculer.
  Future<void> _restore() async {
    final (typed, _) = await (_keeper.load(), _calculator.restore()).wait;
    if (!mounted) return;
    void keep() => _keeper.save(_calculator.entry);
    _calculator
      ..resume(typed)
      ..addListener(keep);
    keep();
  }

  @override
  void dispose() {
    _calculator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CalculatorScreen(
    controller: _calculator,
    panel: widget.setup.panel,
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
