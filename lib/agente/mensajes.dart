/// Mensajes que muestra el chat. Además de usuario y agente, hay mensajes
/// de TRAZABILIDAD: cuándo el agente decide usar una herramienta (nombre y
/// argumentos) y qué resultado devolvió la app.
library;

enum TipoMensaje {
  usuario,
  agente,
  llamadaHerramienta,
  resultadoHerramienta,
  aviso,
  error,
}

class MensajeChat {
  MensajeChat._({
    required this.tipo,
    required this.texto,
    this.herramienta,
    this.datos,
    this.esError = false,
    DateTime? fecha,
  }) : fecha = fecha ?? DateTime.now();

  final TipoMensaje tipo;
  final String texto;
  final String? herramienta;
  final Map<String, Object?>? datos;
  final bool esError;
  final DateTime fecha;

  factory MensajeChat.usuario(String texto) => MensajeChat._(tipo: TipoMensaje.usuario, texto: texto);

  factory MensajeChat.agente(String texto) => MensajeChat._(tipo: TipoMensaje.agente, texto: texto);

  factory MensajeChat.llamada(String herramienta, Map<String, Object?> argumentos) => MensajeChat._(
        tipo: TipoMensaje.llamadaHerramienta,
        texto: 'El agente decidió usar la herramienta "$herramienta"',
        herramienta: herramienta,
        datos: argumentos,
      );

  factory MensajeChat.resultado(String herramienta, Map<String, Object?> resultado) {
    final esError = resultado['ok'] == false;
    return MensajeChat._(
      tipo: TipoMensaje.resultadoHerramienta,
      texto: esError ? 'La app devolvió un error de "$herramienta"' : 'Resultado de "$herramienta" (ejecutado por la app)',
      herramienta: herramienta,
      datos: resultado,
      esError: esError,
    );
  }

  factory MensajeChat.aviso(String texto) => MensajeChat._(tipo: TipoMensaje.aviso, texto: texto);

  factory MensajeChat.error(String texto) => MensajeChat._(tipo: TipoMensaje.error, texto: texto, esError: true);
}
