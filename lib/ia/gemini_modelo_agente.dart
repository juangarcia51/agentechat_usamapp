import 'package:firebase_ai/firebase_ai.dart';

import '../agente/herramienta.dart';
import '../agente/modelo_agente.dart';

/// Implementación con Gemini mediante Firebase AI Logic (paquete firebase_ai).
///
/// d) CREDENCIAL: aquí NO hay ninguna clave de Gemini. La llamada pasa por el
/// proxy de Firebase AI Logic, que guarda la credencial de Gemini en el
/// proyecto de Firebase (consola > AI Logic). La app solo se identifica con
/// la configuración de Firebase de `firebase_options.dart`.
class GeminiModeloAgente implements ModeloAgente {
  GeminiModeloAgente({required List<Herramienta> herramientas}) {
    _modelo = FirebaseAI.googleAI().generativeModel(
      model: nombreModelo,
      systemInstruction: Content.system(instruccionesSistema),
      tools: [
        Tool.functionDeclarations(
          herramientas.map((h) => h.declaracion).toList(),
        ),
      ],
      generationConfig: GenerationConfig(temperature: 0.2),
    );
    _chat = _modelo.startChat();
  }

  /// Si tu plantilla ya usaba otro modelo que funciona en tu proyecto,
  /// pon aquí ese mismo nombre.
  static const nombreModelo = 'gemini-3.5-flash-lite';

  static const instruccionesSistema = '''
Eres "Cabal", un asistente en español, amigable y claro, que ayuda a dividir cuentas entre amigos.

Herramienta disponible: dividir_cuenta(total, personas, porcentaje_propina, redondeo opcional).

Reglas:
1. Usa dividir_cuenta SOLO cuando el usuario quiera saber cuánto paga cada persona y tengas los tres datos: total, personas y porcentaje de propina.
2. Si falta alguno de esos datos, NO llames a la herramienta y NO inventes valores: pregunta exactamente el dato que falta.
3. Si el usuario da un valor que parece inválido (monto negativo, cero personas, propina fuera de rango), pásalo tal cual a la herramienta: la app lo valida. Si la herramienta responde {"ok": false}, explica el error con palabras sencillas y pide el dato corregido.
4. Para saludos, preguntas generales o temas que no sean dividir una cuenta, responde directamente sin usar la herramienta.
5. Cuando uses la herramienta, tu respuesta final debe basarse ÚNICAMENTE en el resultado devuelto: no recalcules ni cambies cifras. Menciona propina, total con propina y monto por persona en dólares con 2 decimales, e incluye la "nota" si existe.
6. Responde de forma breve, amable y fácil de entender.
''';

  late final GenerativeModel _modelo;
  late ChatSession _chat;

  @override
  Future<RespuestaModelo> enviarMensaje(String texto) async {
    final respuesta = await _chat.sendMessage(Content.text(texto));
    return _convertir(respuesta);
  }

  /// c) Los resultados vuelven al modelo con Content.functionResponses.
  /// ChatSession guarda en el historial la llamada del modelo y esta respuesta.
  @override
  Future<RespuestaModelo> enviarResultados(
    List<ResultadoHerramienta> resultados,
  ) async {
    final contenido = Content.functionResponses(
      resultados.map((r) => FunctionResponse(r.nombre, r.respuesta)).toList(),
    );
    final respuesta = await _chat.sendMessage(contenido);
    return _convertir(respuesta);
  }

  @override
  void reiniciarConversacion() {
    _chat = _modelo.startChat();
  }

  RespuestaModelo _convertir(GenerateContentResponse respuesta) {
    final llamadas = respuesta.functionCalls
        .map(
          (c) => LlamadaHerramienta(c.name, Map<String, Object?>.from(c.args)),
        )
        .toList();
    String? texto;
    try {
      texto = respuesta.text;
    } catch (_) {
      texto = null; // p. ej. respuesta bloqueada por seguridad
    }
    return RespuestaModelo(texto: texto, llamadas: llamadas);
  }
}
