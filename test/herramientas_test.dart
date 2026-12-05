import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:agente_tareas/dominio/validadores.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final h = DividirCuentaHerramienta();

  test('calcula propina y monto por persona', () async {
    final r = await h.ejecutar({'total': 86.40, 'personas': 4, 'porcentaje_propina': 10});
    expect(r['ok'], true);
    expect(r['propina'], 8.64);
    expect(r['total_con_propina'], 95.04);
    expect(r['monto_por_persona'], 23.76);
  });

  test('reparte centavos sobrantes en modo exacto', () async {
    final r = await h.ejecutar({'total': 100, 'personas': 3, 'porcentaje_propina': 0});
    expect(r['monto_por_persona'], 33.34);
    expect(r['monto_minimo_por_persona'], 33.33);
    expect(r['total_recaudado'], 100.0);
  });

  test('redondeo arriba', () async {
    final r = await h.ejecutar({'total': 100, 'personas': 3, 'porcentaje_propina': 0, 'redondeo': 'arriba'});
    expect(r['monto_por_persona'], 34.0);
    expect(r['nota'], contains('sobran'));
  });

  test('acepta personas como 4.0 (JSON)', () async {
    final r = await h.ejecutar({'total': 40, 'personas': 4.0, 'porcentaje_propina': 0});
    expect(r['monto_por_persona'], 10.0);
  });

  group('validación', () {
    Future<void> esperaError(Map<String, Object?> args, String campo) async {
      await expectLater(
        h.ejecutar(args),
        throwsA(isA<ErrorValidacion>().having((e) => e.campo, 'campo', campo)),
      );
    }

    test('monto negativo', () => esperaError({'total': -30, 'personas': 2, 'porcentaje_propina': 10}, 'total'));
    test('cero personas', () => esperaError({'total': 50, 'personas': 0, 'porcentaje_propina': 10}, 'personas'));
    test('personas no entero', () => esperaError({'total': 50, 'personas': 2.5, 'porcentaje_propina': 10}, 'personas'));
    test('propina fuera de rango',
        () => esperaError({'total': 50, 'personas': 2, 'porcentaje_propina': 150}, 'porcentaje_propina'));
    test('falta propina', () => esperaError({'total': 50, 'personas': 2}, 'porcentaje_propina'));
    test('redondeo no permitido',
        () => esperaError({'total': 50, 'personas': 2, 'porcentaje_propina': 10, 'redondeo': 'abajo'}, 'redondeo'));
    test('argumento desconocido',
        () => esperaError({'total': 50, 'personas': 2, 'porcentaje_propina': 10, 'moneda': 'EUR'}, 'moneda'));
  });
}
