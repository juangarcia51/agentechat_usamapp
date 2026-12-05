import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la declaración tiene nombre verbo_objeto, descripción y parámetros tipados', () {
    final json = DividirCuentaHerramienta().declaracion.toJson();
    expect(json['name'], 'dividir_cuenta');
    expect(json['name'], matches(RegExp(r'^[a-z]+_[a-z]+$')));
    expect(json['description'], contains('Úsala cuando'));

    final params = json['parameters'] as Map<String, Object?>;
    final props = params['properties'] as Map<String, Object?>;
    expect(props.keys, containsAll(['total', 'personas', 'porcentaje_propina', 'redondeo']));

    final requeridos = (params['required'] as List).cast<String>();
    expect(requeridos, containsAll(['total', 'personas', 'porcentaje_propina']));
    expect(requeridos, isNot(contains('redondeo')));

    final redondeo = props['redondeo'] as Map<String, Object?>;
    expect(redondeo['enum'], ['exacto', 'arriba']);
  });
}
