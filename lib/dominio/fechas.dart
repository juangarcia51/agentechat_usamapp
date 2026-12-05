/// Utilidades de fecha/hora para mostrar la hora de cada mensaje del chat.
library;

String dosDigitos(int n) => n.toString().padLeft(2, '0');

/// "14:05"
String formatearHora(DateTime fecha) => '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';

/// "05/12/2026 14:05"
String formatearFechaHora(DateTime fecha) =>
    '${dosDigitos(fecha.day)}/${dosDigitos(fecha.month)}/${fecha.year} ${formatearHora(fecha)}';
