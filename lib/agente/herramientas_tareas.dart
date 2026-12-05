import 'package:firebase_ai/firebase_ai.dart';

import '../dominio/tarea.dart';
import '../dominio/validadores.dart';
import 'herramienta.dart';

/// Herramienta: dividir_cuenta(total, personas, porcentaje_propina [, redondeo])
///
/// Solo CALCULA: no escribe en base de datos, no envía nada, no cambia
/// ningún estado. Por eso [modificaDatos] es false y no requiere
/// confirmación humana (Aprobar / Rechazar).
class DividirCuentaHerramienta implements Herramienta {
  static const nombreHerramienta = 'dividir_cuenta';
  static const valoresRedondeo = ['exacto', 'arriba'];

  // Límites de negocio (también se explican en la declaración).
  static const totalMaximo = 1000000.0;
  static const personasMin = 1;
  static const personasMax = 100;
  static const propinaMin = 0.0;
  static const propinaMax = 100.0;

  @override
  String get nombre => nombreHerramienta;

  @override
  bool get modificaDatos => false;

  // a) FunctionDeclaration ---------------------------------------------------
  // La DESCRIPCIÓN es lo que el modelo lee para decidir si usar la
  // herramienta: dice cuándo usarla, cuándo NO y qué hacer si falta un dato.
  @override
  FunctionDeclaration get declaracion => FunctionDeclaration(
        nombreHerramienta,
        'Calcula cuánto debe pagar cada persona al dividir una cuenta '
        '(restaurante, bar, salida, gasto compartido) incluyendo la propina. '
        'Úsala cuando el usuario pida dividir, repartir o calcular cuánto le toca '
        'a cada uno y haya dado el total, el número de personas y el porcentaje '
        'de propina. NO la uses para saludos, preguntas generales ni otros cálculos. '
        'Si falta alguno de esos tres datos, pregunta al usuario en lugar de inventarlo. '
        'Pasa los valores tal como los dio el usuario: la app los valida y, si son '
        'inválidos, devuelve {"ok": false, "error": ...}.',
        parameters: {
          'total': Schema.number(
            description: 'Monto total de la cuenta ANTES de la propina, en dólares (USD). '
                'Debe ser mayor que 0 y como máximo 1000000. Ejemplo: 86.40',
          ),
          'personas': Schema.integer(
            description: 'Número de personas entre las que se divide la cuenta. '
                'Entero entre 1 y 100. Ejemplo: 4',
          ),
          'porcentaje_propina': Schema.number(
            description: 'Porcentaje de propina entre 0 y 100. Ejemplo: 10 significa 10 %. '
                'Usa 0 solo si el usuario dice explícitamente que no deja propina.',
          ),
          'redondeo': Schema.enumString(
            enumValues: valoresRedondeo,
            description: 'Cómo redondear lo que paga cada persona. '
                '"exacto" (por defecto): reparte al centavo. '
                '"arriba": redondea al dólar superior para que nadie maneje centavos.',
          ),
        },
        optionalParameters: ['redondeo'],
      );

  // b) Ejecución + validación ------------------------------------------------
  // La ejecuta la APP, no el modelo. Ningún valor se usa sin validarse antes.
  @override
  Future<Map<String, Object?>> ejecutar(Map<String, Object?> argumentos) async {
    Validadores.sinCamposDesconocidos(
      argumentos,
      {'total', 'personas', 'porcentaje_propina', 'redondeo'},
    );

    final total = Validadores.numeroPositivo(argumentos, 'total', maximo: totalMaximo);
    final personas = Validadores.enteroEnRango(
      argumentos,
      'personas',
      min: personasMin,
      max: personasMax,
    );
    final propina = Validadores.numeroEnRango(
      argumentos,
      'porcentaje_propina',
      min: propinaMin,
      max: propinaMax,
    );
    final redondeo = Validadores.opcionPermitida(
      argumentos,
      'redondeo',
      valoresRedondeo,
      porDefecto: 'exacto',
    );

    return DivisionCuenta.calcular(
      total: total,
      personas: personas,
      porcentajePropina: propina,
      redondeo: redondeo,
    ).aJson();
  }
}

/// Herramientas que la app pone a disposición del modelo.
List<Herramienta> crearHerramientas() => [DividirCuentaHerramienta()];
