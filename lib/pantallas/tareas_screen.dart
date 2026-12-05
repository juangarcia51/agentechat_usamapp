import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agente/agente.dart';
import '../estado/providers.dart';
import '../ia/gemini_modelo_agente.dart';

/// Pantalla de apoyo para el video: muestra la declaración exacta que se
/// envía a Gemini, las instrucciones del sistema y por qué la herramienta
/// no necesita confirmación humana.
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final herramientas = ref.watch(herramientasProvider);
    final Agente agente = ref.watch(agenteProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const json = JsonEncoder.withIndent('  ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Herramienta de Cuentas Cabales'),
        leading: const Icon(Icons.payments_outlined),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final h in herramientas) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.receipt_long_outlined, color: cs.primary),
                          const SizedBox(width: 8),
                          Text(h.nombre, style: tt.titleLarge?.copyWith(fontFamily: 'monospace')),
                          const Spacer(),
                          Chip(
                            label: Text(h.modificaDatos ? 'Modifica datos' : 'Solo calcula'),
                            avatar: Icon(h.modificaDatos ? Icons.edit_note : Icons.calculate_outlined, size: 16),
                          ),
                        ]),
                        const SizedBox(height: 12),
                        Text('FunctionDeclaration enviada a Gemini', style: tt.labelLarge),
                        const SizedBox(height: 6),
                        _Codigo(json.convert(h.declaracion.toJson())),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('¿Por qué no pide aprobación?', style: tt.titleMedium),
                      const SizedBox(height: 8),
                      const Text(
                        'dividir_cuenta es una función pura: recibe números y devuelve números. '
                        'No guarda, borra ni envía nada, y ejecutarla dos veces da el mismo resultado. '
                        'Si el resultado no le sirve al usuario, simplemente lo ignora: no hay nada que deshacer. '
                        'Quien la ejecuta es la app (no el modelo), así que la app decide los límites: '
                        'valida cada argumento y limita las iteraciones. El agente sí tiene soporte de '
                        'confirmación para herramientas con modificaDatos = true.',
                      ),
                      const SizedBox(height: 12),
                      Text('Máximo de iteraciones del bucle: ${agente.maxIteraciones}', style: tt.labelLarge),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Instrucciones del sistema · modelo ${GeminiModeloAgente.nombreModelo}',
                          style: tt.titleMedium),
                      const SizedBox(height: 8),
                      _Codigo(GeminiModeloAgente.instruccionesSistema.trim()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Codigo extends StatelessWidget {
  const _Codigo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(texto, style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.4)),
    );
  }
}
