import 'package:agente_tareas/app.dart';
import 'package:agente_tareas/estado/providers.dart';
import 'package:agente_tareas/ia/modelo_simulado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('el chat muestra la traza de la herramienta y la respuesta', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    await tester.pumpWidget(ProviderScope(
      overrides: [modeloAgenteProvider.overrideWithValue(ModeloSimulado())],
      child: const App(),
    ));

    expect(find.text('Cuentas Cabales'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Divide 86.40 entre 4 con 10 de propina');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(find.text('DECISIÓN DEL AGENTE · LLAMADA A HERRAMIENTA'), findsOneWidget);
    expect(find.text('RESULTADO · EJECUTADO POR LA APP'), findsOneWidget);
    expect(find.textContaining('23.76'), findsWidgets);
  });
}
