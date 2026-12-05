/// Validación de los argumentos que el MODELO propone para una herramienta.
///
/// El modelo solo *propone* argumentos; la app NO confía en ellos. Antes de
/// ejecutar cualquier cálculo, cada valor pasa por estas funciones. Si algo
/// falla se lanza [ErrorValidacion], que el agente convierte en una
/// observación (`{"ok": false, "error": ...}`) y se la devuelve al modelo.
library;

class ErrorValidacion implements Exception {
  const ErrorValidacion(this.campo, this.mensaje);

  final String campo;
  final String mensaje;

  Map<String, Object?> aJson() => {
        'ok': false,
        'error': mensaje,
        'campo': campo,
      };

  @override
  String toString() => 'ErrorValidacion($campo): $mensaje';
}

class Validadores {
  Validadores._();

  /// Lee un número aunque el modelo lo envíe como int, double o texto.
  static double _leerNumero(Map<String, Object?> args, String campo) {
    if (!args.containsKey(campo) || args[campo] == null) {
      throw ErrorValidacion(campo, 'Falta el dato obligatorio "$campo".');
    }
    final valor = args[campo];
    double? numero;
    if (valor is num) {
      numero = valor.toDouble();
    } else if (valor is String) {
      numero = double.tryParse(valor.replaceAll(',', '.').replaceAll(r'$', '').trim());
    }
    if (numero == null || numero.isNaN || numero.isInfinite) {
      throw ErrorValidacion(campo, 'El valor de "$campo" ($valor) no es un número válido.');
    }
    return numero;
  }

  /// Número estrictamente mayor que 0 y como máximo [maximo].
  static double numeroPositivo(
    Map<String, Object?> args,
    String campo, {
    double maximo = 1000000,
  }) {
    final n = _leerNumero(args, campo);
    if (n <= 0) {
      throw ErrorValidacion(campo, 'El "$campo" debe ser mayor que 0 (se recibió $n).');
    }
    if (n > maximo) {
      throw ErrorValidacion(campo, 'El "$campo" no puede superar $maximo (se recibió $n).');
    }
    return n;
  }

  /// Número dentro de [min, max] (incluidos).
  static double numeroEnRango(
    Map<String, Object?> args,
    String campo, {
    required double min,
    required double max,
  }) {
    final n = _leerNumero(args, campo);
    if (n < min || n > max) {
      throw ErrorValidacion(campo, 'El "$campo" debe estar entre $min y $max (se recibió $n).');
    }
    return n;
  }

  /// Entero dentro de [min, max]. Acepta 4.0 pero rechaza 2.5.
  static int enteroEnRango(
    Map<String, Object?> args,
    String campo, {
    required int min,
    required int max,
  }) {
    final n = _leerNumero(args, campo);
    if (n != n.roundToDouble()) {
      throw ErrorValidacion(campo, 'El "$campo" debe ser un número entero (se recibió $n).');
    }
    final entero = n.toInt();
    if (entero < min || entero > max) {
      throw ErrorValidacion(campo, 'El "$campo" debe estar entre $min y $max (se recibió $entero).');
    }
    return entero;
  }

  /// Texto que debe ser uno de los [permitidos]. Si no viene y hay
  /// [porDefecto], se usa ese valor.
  static String opcionPermitida(
    Map<String, Object?> args,
    String campo,
    List<String> permitidos, {
    String? porDefecto,
  }) {
    final valor = args[campo];
    if (valor == null) {
      if (porDefecto != null) return porDefecto;
      throw ErrorValidacion(campo, 'Falta el dato obligatorio "$campo".');
    }
    final texto = valor.toString().trim().toLowerCase();
    if (!permitidos.contains(texto)) {
      throw ErrorValidacion(
        campo,
        'El valor "$valor" no está permitido para "$campo". Valores permitidos: ${permitidos.join(', ')}.',
      );
    }
    return texto;
  }

  /// Rechaza argumentos que la declaración no define.
  static void sinCamposDesconocidos(Map<String, Object?> args, Set<String> conocidos) {
    final extra = args.keys.where((k) => !conocidos.contains(k)).toList();
    if (extra.isNotEmpty) {
      throw ErrorValidacion(extra.first, 'Argumento desconocido: ${extra.join(', ')}.');
    }
  }
}
