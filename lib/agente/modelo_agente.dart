/// Abstracción del modelo de lenguaje. El [Agente] no sabe si habla con
/// Gemini o con un modelo simulado (para tests / demo sin conexión).
library;

/// El modelo pide ejecutar una herramienta (equivale a `FunctionCall`).
class LlamadaHerramienta {
  const LlamadaHerramienta(this.nombre, this.argumentos);

  final String nombre;
  final Map<String, Object?> argumentos;
}

/// Resultado que la APP devuelve al modelo (equivale a `FunctionResponse`).
class ResultadoHerramienta {
  const ResultadoHerramienta(this.nombre, this.respuesta);

  final String nombre;
  final Map<String, Object?> respuesta;
}

class RespuestaModelo {
  const RespuestaModelo({this.texto, this.llamadas = const []});

  final String? texto;
  final List<LlamadaHerramienta> llamadas;

  bool get pideHerramientas => llamadas.isNotEmpty;
}

abstract class ModeloAgente {
  /// Envía el mensaje del usuario y devuelve texto o llamadas a herramientas.
  Future<RespuestaModelo> enviarMensaje(String texto);

  /// Devuelve al modelo los resultados de las herramientas
  /// (en Gemini: `Content.functionResponses`).
  Future<RespuestaModelo> enviarResultados(List<ResultadoHerramienta> resultados);

  /// Empieza una conversación nueva (limpia el historial del modelo).
  void reiniciarConversacion();
}
