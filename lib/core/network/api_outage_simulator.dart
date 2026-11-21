import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Interruptor de depuración para simular que PokeAPI está caída aunque haya
/// red (prueba PA-08).
///
/// Mientras está activo, la descarga del catálogo falla con un error de
/// servidor y el health check responde «no disponible». Se enciende con
/// `OutageSimulationSwitch` (ver `lib/core/debug/`).
class ApiOutageSimulator extends Notifier<bool> {
  @override
  bool build() => false;

  // Método explícito en lugar de un setter: así se llama con claridad desde
  // un `onChanged`.
  void setDown(bool isDown) => state = isDown;
}

final apiOutageSimulatorProvider = NotifierProvider<ApiOutageSimulator, bool>(
  ApiOutageSimulator.new,
);
