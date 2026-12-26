import 'package:flutter/services.dart';

/// Ce que l'app demande à sa fenêtre Android et que Flutter ne sait pas faire.
/// `MainActivity` y répond.
abstract final class AppWindow {
  static const _channel = MethodChannel('calcoeur/window');

  /// Suspend le geste retour entre [top] et [bottom], en pixels.
  static void reserveEdges(int top, int bottom) =>
      _channel.invokeMethod<void>('reserveEdges', [top, bottom]).ignore();

  /// Empêche l'écran de s'éteindre, ou l'y autorise à nouveau.
  static void keepAwake({required bool isAwake}) =>
      _channel.invokeMethod<void>('keepAwake', isAwake).ignore();
}
