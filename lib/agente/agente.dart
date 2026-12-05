import '../dominio/validadores.dart';
import 'herramienta.dart';
import 'mensajes.dart';
import 'modelo_agente.dart';

/// Callback de control humano: devuelve true si el usuario aprueba.
typedef ConfirmarHerramienta = Future<bool> Function(LlamadaHerramienta llamada);

/// c) Bucle agéntico con límite de iteraciones.
///
/// 1. Envía el mensaje del usuario al modelo.
/// 2. Si el modelo pide herramientas, la APP las valida y ejecuta.
/// 3. Los resultados (o errores) vuelven al modelo como observación
///    (`Content.functionResponses` en Gemini).
/// 4. Se repite hasta que el modelo responda con texto o se llegue a
///    [maxIteraciones]. Ningún error cierra la app.
class Agente {
  Agente({
    required this.modelo,
    required List<Herramienta> herramientas,
    this.confirmar,
    this.maxIteraciones = 5,
  }) : _herramientas = {for (final h in herramientas) h.nombre: h};

  final ModeloAgente modelo;
  final Map<String, Herramienta> _herramientas;
  final ConfirmarHerramienta? confirmar;
  final int maxIteraciones;

  /// Emite cada paso (decisión, resultado, respuesta) para mostrarlo en el chat.
  Stream<MensajeChat> procesar(String textoUsuario) async* {
    try {
      var respuesta = await modelo.enviarMensaje(textoUsuario);

      for (var iteracion = 1; iteracion <= maxIteraciones; iteracion++) {
        // Sin llamadas: el modelo ya redactó la respuesta final.
        if (!respuesta.pideHerramientas) {
          final texto = respuesta.texto?.trim();
          yield MensajeChat.agente(
            (texto == null || texto.isEmpty) ? 'No recibí una respuesta. ¿Puedes intentarlo de nuevo?' : texto,
          );
          return;
        }

        // Texto que el modelo pudo incluir junto con la llamada.
        final previo = respuesta.texto?.trim();
        if (previo != null && previo.isNotEmpty) {
          yield MensajeChat.agente(previo);
        }

        final resultados = <ResultadoHerramienta>[];
        for (final llamada in respuesta.llamadas) {
          // Trazabilidad: nombre y argumentos ANTES de ejecutar.
          yield MensajeChat.llamada(llamada.nombre, llamada.argumentos);

          final resultado = await _ejecutarHerramienta(llamada);

          // Trazabilidad: resultado ANTES de la respuesta final.
          yield MensajeChat.resultado(llamada.nombre, resultado);
          resultados.add(ResultadoHerramienta(llamada.nombre, resultado));
        }

        // Devolvemos los resultados al modelo para que redacte la respuesta.
        respuesta = await modelo.enviarResultados(resultados);
      }

      // Se agotaron las iteraciones y el modelo sigue pidiendo herramientas.
      // Reiniciamos la sesión para no dejar llamadas sin respuesta en el
      // historial del modelo.
      modelo.reiniciarConversacion();
      yield MensajeChat.aviso(
        'Llegué al límite de $maxIteraciones intentos sin una respuesta final. '
        'Pausé el proceso para evitar un bucle. ¿Puedes reformular tu pedido?',
      );
    } catch (e) {
      // Errores de red, cuota, Firebase, etc.: se informan, la app sigue viva.
      yield MensajeChat.error('No pude comunicarme con Cabal: $e');
    }
  }

  /// La APP (no el modelo) ejecuta la herramienta. Todo error se convierte
  /// en una observación `{"ok": false, "error": ...}`.
  Future<Map<String, Object?>> _ejecutarHerramienta(LlamadaHerramienta llamada) async {
    final herramienta = _herramientas[llamada.nombre];
    if (herramienta == null) {
      return {
        'ok': false,
        'error': 'La herramienta "${llamada.nombre}" no existe. '
            'Herramientas disponibles: ${_herramientas.keys.join(', ')}.',
      };
    }

    // Control humano solo si la herramienta modifica datos.
    if (herramienta.modificaDatos) {
      final aprobado = confirmar != null && await confirmar!(llamada);
      if (!aprobado) {
        return {
          'ok': false,
          'error': 'El usuario rechazó la ejecución de "${llamada.nombre}". No se modificó nada.',
        };
      }
    }

    try {
      return await herramienta.ejecutar(llamada.argumentos);
    } on ErrorValidacion catch (e) {
      return e.aJson();
    } catch (e) {
      return {'ok': false, 'error': 'Error inesperado al ejecutar "${llamada.nombre}": $e'};
    }
  }
}
