/// Entidad de dominio: el resultado de dividir una cuenta.
///
/// (Se conserva el nombre de archivo de la plantilla. Aquí vive el cálculo
/// puro, sin Flutter ni Firebase, para poder probarlo con tests.)
///
/// Todo se calcula en CENTAVOS enteros para evitar errores de coma flotante
/// (por ejemplo 0.1 + 0.2 != 0.3).
library;

class DivisionCuenta {
  const DivisionCuenta._({
    required this.totalCentavos,
    required this.porcentajePropina,
    required this.propinaCentavos,
    required this.personas,
    required this.redondeo,
    required this.pagosCentavos,
  });

  final int totalCentavos;
  final double porcentajePropina;
  final int propinaCentavos;
  final int personas;
  final String redondeo; // 'exacto' | 'arriba'
  final List<int> pagosCentavos; // lo que paga cada persona

  int get totalConPropinaCentavos => totalCentavos + propinaCentavos;
  int get recaudadoCentavos => pagosCentavos.fold(0, (a, b) => a + b);
  int get sobranteCentavos => recaudadoCentavos - totalConPropinaCentavos;
  int get montoMayorCentavos => pagosCentavos.reduce((a, b) => a > b ? a : b);
  int get montoMenorCentavos => pagosCentavos.reduce((a, b) => a < b ? a : b);

  /// Supone que los argumentos YA fueron validados.
  factory DivisionCuenta.calcular({
    required double total,
    required int personas,
    required double porcentajePropina,
    String redondeo = 'exacto',
  }) {
    final totalC = (total * 100).round();
    final propinaC = (totalC * porcentajePropina / 100).round();
    final conPropina = totalC + propinaC;

    late final List<int> pagos;
    if (redondeo == 'arriba') {
      // Cada persona paga el mismo monto redondeado al dólar superior.
      final porPersonaDolares = (conPropina / personas / 100).ceil();
      pagos = List.filled(personas, porPersonaDolares * 100);
    } else {
      // Reparto exacto: los centavos sobrantes se reparten de 1 en 1.
      final base = conPropina ~/ personas;
      final resto = conPropina % personas;
      pagos = List.generate(personas, (i) => base + (i < resto ? 1 : 0));
    }

    return DivisionCuenta._(
      totalCentavos: totalC,
      porcentajePropina: porcentajePropina,
      propinaCentavos: propinaC,
      personas: personas,
      redondeo: redondeo,
      pagosCentavos: pagos,
    );
  }

  static double _d(int centavos) => centavos / 100;

  /// Lo que se devuelve al modelo dentro de `FunctionResponse`.
  Map<String, Object?> aJson() {
    final notas = <String>[];
    if (redondeo == 'exacto' && montoMayorCentavos != montoMenorCentavos) {
      final cuantos = pagosCentavos.where((p) => p == montoMayorCentavos).length;
      notas.add('$cuantos persona(s) pagan \$0.01 más para cuadrar los centavos.');
    }
    if (sobranteCentavos > 0) {
      notas.add('Al redondear hacia arriba sobran \$${_d(sobranteCentavos).toStringAsFixed(2)}.');
    }
    return {
      'ok': true,
      'moneda': 'USD',
      'total': _d(totalCentavos),
      'porcentaje_propina': porcentajePropina,
      'propina': _d(propinaCentavos),
      'total_con_propina': _d(totalConPropinaCentavos),
      'personas': personas,
      'redondeo': redondeo,
      'monto_por_persona': _d(montoMayorCentavos),
      if (montoMayorCentavos != montoMenorCentavos) 'monto_minimo_por_persona': _d(montoMenorCentavos),
      'total_recaudado': _d(recaudadoCentavos),
      if (notas.isNotEmpty) 'nota': notas.join(' '),
    };
  }
}
