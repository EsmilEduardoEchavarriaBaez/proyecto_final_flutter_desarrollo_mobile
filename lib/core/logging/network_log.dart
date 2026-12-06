import 'package:flutter/foundation.dart';

/// Escribe en la consola de depuración lo que pasa con las peticiones a
/// PokeAPI: qué consulta se envió y cómo terminó.
///
/// Sirve para mostrar en vivo las consultas GraphQL (PA-02) y los fallos
/// (PA-08). Solo escribe en modo debug; en release no hace nada.
void logNetwork(String message) {
  if (kDebugMode) debugPrint('[PokeAPI] $message');
}
