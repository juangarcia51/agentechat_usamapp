import '../agente/modelo_agente.dart';

/// Modelo falso y determinista para tests y para probar la UI sin Firebase
/// (`flutter run -d chrome --dart-define=USAR_SIMULADO=true`).
/// NO se usa en el video: ahí se usa Gemini.
class ModeloSimulado implements ModeloAgente {
  static final _numero = RegExp(r'-?\d+(?:[.,]\d+)?');
  static const _palabrasClave = ['divid', 'repart', 'cuenta', 'cuánto paga', 'cuanto paga', 'propina'];

  /// Permite forzar una llamada a una herramienta inexistente en tests.
  String nombreHerramienta = 'dividir_cuenta';

  @override
  Future<RespuestaModelo> enviarMensaje(String texto) async {
    final t = texto.toLowerCase();
    final quiereDividir = _palabrasClave.any(t.contains);
    if (!quiereDividir) {
      return const RespuestaModelo(
        texto: '¡Hola! Puedo ayudarte a dividir una cuenta. '
            'Dime el total, cuántas personas son y qué porcentaje de propina quieren dejar.',
      );
    }

    final numeros = _numero.allMatches(t).map((m) => double.parse(m.group(0)!.replaceAll(',', '.'))).toList();
    if (numeros.length < 3) {
      const faltan = ['el total de la cuenta', 'cuántas personas son', 'el porcentaje de propina'];
      return RespuestaModelo(texto: 'Me falta un dato: ¿${faltan[numeros.length]}?');
    }

    return RespuestaModelo(llamadas: [
      LlamadaHerramienta(nombreHerramienta, {
        'total': numeros[0],
        'personas': numeros[1],
        'porcentaje_propina': numeros[2],
      }),
    ]);
  }

  @override
  Future<RespuestaModelo> enviarResultados(List<ResultadoHerramienta> resultados) async {
    final r = resultados.first.respuesta;
    if (r['ok'] != true) {
      return RespuestaModelo(texto: 'No pude hacer el cálculo: ${r['error']} ¿Me das el dato corregido?');
    }
    return RespuestaModelo(
      texto: 'Con ${r['porcentaje_propina']} % de propina (\$${r['propina']}), '
          'el total es \$${r['total_con_propina']}. '
          'Cada persona paga \$${r['monto_por_persona']}.',
    );
  }

  @override
  void reiniciarConversacion() {}
}
