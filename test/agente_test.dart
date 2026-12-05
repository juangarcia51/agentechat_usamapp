import 'package:agente_tareas/agente/agente.dart';
import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:agente_tareas/agente/mensajes.dart';
import 'package:agente_tareas/agente/modelo_agente.dart';
import 'package:agente_tareas/ia/modelo_simulado.dart';
import 'package:flutter_test/flutter_test.dart';

/// Modelo que SIEMPRE pide la herramienta, para probar el límite.
class _ModeloTerco implements ModeloAgente {
  int reinicios = 0;
  int envios = 0;

  RespuestaModelo get _llamada => const RespuestaModelo(llamadas: [
        LlamadaHerramienta('dividir_cuenta', {'total': 10, 'personas': 2, 'porcentaje_propina': 0}),
      ]);

  @override
  Future<RespuestaModelo> enviarMensaje(String texto) async => _llamada;

  @override
  Future<RespuestaModelo> enviarResultados(List<ResultadoHerramienta> r) async {
    envios++;
    return _llamada;
  }

  @override
  void reiniciarConversacion() => reinicios++;
}

class _ModeloQueFalla implements ModeloAgente {
  @override
  Future<RespuestaModelo> enviarMensaje(String texto) => Future.error(Exception('sin conexión'));
  @override
  Future<RespuestaModelo> enviarResultados(List<ResultadoHerramienta> r) => Future.error(Exception('x'));
  @override
  void reiniciarConversacion() {}
}

void main() {
  Agente crear(ModeloAgente m) => Agente(modelo: m, herramientas: crearHerramientas(), maxIteraciones: 3);

  test('usa la herramienta: llamada, resultado y respuesta final en orden', () async {
    final msgs = await crear(ModeloSimulado()).procesar('Divide 86.40 entre 4 con 10 de propina').toList();
    expect(msgs.map((m) => m.tipo), [
      TipoMensaje.llamadaHerramienta,
      TipoMensaje.resultadoHerramienta,
      TipoMensaje.agente,
    ]);
    expect(msgs[1].datos!['monto_por_persona'], 23.76);
    expect(msgs[2].texto, contains('23.76'));
  });

  test('no usa la herramienta para un saludo', () async {
    final msgs = await crear(ModeloSimulado()).procesar('Hola').toList();
    expect(msgs, hasLength(1));
    expect(msgs.single.tipo, TipoMensaje.agente);
  });

  test('error de validación vuelve al modelo como observación', () async {
    final msgs = await crear(ModeloSimulado()).procesar('Divide 50 entre 0 personas con 10 de propina').toList();
    expect(msgs[1].esError, true);
    expect(msgs[1].datos!['campo'], 'personas');
    expect(msgs.last.tipo, TipoMensaje.agente);
  });

  test('herramienta inexistente se devuelve como error', () async {
    final m = ModeloSimulado()..nombreHerramienta = 'borrar_cuenta';
    final msgs = await crear(m).procesar('Divide 50 entre 2 con 10').toList();
    expect(msgs[1].esError, true);
    expect(msgs[1].datos!['error'], contains('no existe'));
  });

  test('respeta el máximo de iteraciones', () async {
    final m = _ModeloTerco();
    final msgs = await crear(m).procesar('x').toList();
    expect(m.envios, 3);
    expect(m.reinicios, 1);
    expect(msgs.last.tipo, TipoMensaje.aviso);
  });

  test('un error del modelo no rompe la app', () async {
    final msgs = await crear(_ModeloQueFalla()).procesar('hola').toList();
    expect(msgs.single.tipo, TipoMensaje.error);
  });
}
