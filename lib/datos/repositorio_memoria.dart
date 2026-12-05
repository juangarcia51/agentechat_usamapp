import '../agente/mensajes.dart';
import '../dominio/repositorio_tareas.dart';

/// Implementación en memoria (se pierde al recargar la página).
class RepositorioMemoria implements RepositorioTareas {
  final List<MensajeChat> _mensajes = [];

  @override
  List<MensajeChat> listar() => List.unmodifiable(_mensajes);

  @override
  void guardar(MensajeChat mensaje) => _mensajes.add(mensaje);

  @override
  void limpiar() => _mensajes.clear();
}
