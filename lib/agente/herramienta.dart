import 'package:firebase_ai/firebase_ai.dart';

/// Contrato de una herramienta que el MODELO puede pedir y la APP ejecuta.
abstract class Herramienta {
  /// Nombre con forma verbo_objeto (debe coincidir con la declaración).
  String get nombre;

  /// Declaración que se envía a Gemini para que sepa cuándo y cómo usarla.
  FunctionDeclaration get declaracion;

  /// Si es true, la app pide Aprobar / Rechazar antes de ejecutarla.
  bool get modificaDatos;

  /// Valida los argumentos y ejecuta. Lanza `ErrorValidacion` si algún
  /// argumento es inválido. Devuelve el JSON que verá el modelo.
  Future<Map<String, Object?>> ejecutar(Map<String, Object?> argumentos);
}
