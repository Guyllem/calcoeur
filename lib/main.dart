import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'features/calculator/data/calculator_setup_loader.dart';

/// Lit l'aspect de la calculatrice avant la première image, pour qu'il ne change
/// pas sous les yeux.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CalcoeurApp(setup: await loadCalculatorSetup(rootBundle)));
}
