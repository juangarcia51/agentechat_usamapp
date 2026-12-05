/// Contrato del repositorio donde se guarda el historial visible del chat.
///
/// (Se conserva el nombre de archivo de la plantilla.) Importante para el
/// video: la herramienta `dividir_cuenta` NO usa este repositorio; solo
/// calcula. El historial lo guarda la UI, no la herramienta.
library;

import '../agente/mensajes.dart';

abstract class RepositorioTareas {
  List<MensajeChat> listar();
  void guardar(MensajeChat mensaje);
  void limpiar();
}
