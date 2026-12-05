import 'package:agente_tareas/ia/modelo_simulado.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final m = ModeloSimulado();

  test('pide la herramienta cuando hay tres datos', () async {
    final r = await m.enviarMensaje('Divide la cuenta de 90 entre 3 con 15 de propina');
    expect(r.pideHerramientas, true);
    expect(r.llamadas.single.argumentos, {'total': 90.0, 'personas': 3.0, 'porcentaje_propina': 15.0});
  });

  test('pregunta si falta la propina', () async {
    final r = await m.enviarMensaje('Divide 120 entre 3');
    expect(r.pideHerramientas, false);
    expect(r.texto, contains('propina'));
  });

  test('responde un saludo sin herramienta', () async {
    final r = await m.enviarMensaje('Hola');
    expect(r.pideHerramientas, false);
  });
}
