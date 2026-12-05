import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agente/agente.dart';
import '../agente/herramienta.dart';
import '../agente/herramientas_tareas.dart';
import '../agente/mensajes.dart';
import '../agente/modelo_agente.dart';
import '../datos/repositorio_memoria.dart';
import '../dominio/repositorio_tareas.dart';
import '../ia/gemini_modelo_agente.dart';
import '../ia/modelo_simulado.dart';

/// `--dart-define=USAR_SIMULADO=true` para probar sin Firebase.
const usarSimulado = bool.fromEnvironment('USAR_SIMULADO');

final herramientasProvider = Provider<List<Herramienta>>((ref) => crearHerramientas());

final modeloAgenteProvider = Provider<ModeloAgente>((ref) {
  if (usarSimulado) return ModeloSimulado();
  return GeminiModeloAgente(herramientas: ref.watch(herramientasProvider));
});

final repositorioProvider = Provider<RepositorioTareas>((ref) => RepositorioMemoria());

final agenteProvider = Provider<Agente>((ref) {
  return Agente(
    modelo: ref.watch(modeloAgenteProvider),
    herramientas: ref.watch(herramientasProvider),
    maxIteraciones: 5,
    // dividir_cuenta no modifica datos, así que nunca se llama a `confirmar`.
    // Si se agregara una herramienta que modifica datos, aquí se conectaría
    // un diálogo Aprobar / Rechazar.
  );
});

class EstadoChat {
  const EstadoChat({this.mensajes = const [], this.procesando = false});

  final List<MensajeChat> mensajes;
  final bool procesando;

  EstadoChat copyWith({List<MensajeChat>? mensajes, bool? procesando}) => EstadoChat(
        mensajes: mensajes ?? this.mensajes,
        procesando: procesando ?? this.procesando,
      );
}

class ChatNotifier extends Notifier<EstadoChat> {
  @override
  EstadoChat build() => EstadoChat(mensajes: ref.read(repositorioProvider).listar());

  RepositorioTareas get _repo => ref.read(repositorioProvider);

  void _agregar(MensajeChat m) {
    _repo.guardar(m);
    state = state.copyWith(mensajes: _repo.listar());
  }

  Future<void> enviar(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || state.procesando) return;

    _agregar(MensajeChat.usuario(limpio));
    state = state.copyWith(procesando: true);
    try {
      await for (final mensaje in ref.read(agenteProvider).procesar(limpio)) {
        _agregar(mensaje);
      }
    } catch (e) {
      _agregar(MensajeChat.error('Ocurrió un error inesperado: $e'));
    } finally {
      state = state.copyWith(procesando: false);
    }
  }

  void reiniciar() {
    ref.read(modeloAgenteProvider).reiniciarConversacion();
    _repo.limpiar();
    state = const EstadoChat();
  }
}

final chatProvider = NotifierProvider<ChatNotifier, EstadoChat>(ChatNotifier.new);
