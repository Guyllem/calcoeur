import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Prépare tous les tests : la police de l'app donne aux textes leur vraie
/// largeur, et un appui qui manque sa cible fait échouer.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  final nunito = FontLoader('Nunito')
    ..addFont(rootBundle.load('assets/fonts/Nunito.ttf'));
  await nunito.load();
  await testMain();
}
