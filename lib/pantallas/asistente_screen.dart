import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agente/mensajes.dart';
import '../dominio/fechas.dart';
import '../estado/providers.dart';
import 'tareas_screen.dart';

/// Pantalla única de chat con trazabilidad visible de la herramienta.
class AsistenteScreen extends ConsumerStatefulWidget {
  const AsistenteScreen({super.key});

  @override
  ConsumerState<AsistenteScreen> createState() => _AsistenteScreenState();
}

class _AsistenteScreenState extends ConsumerState<AsistenteScreen> {
  final _controlador = TextEditingController();
  final _scroll = ScrollController();
  final _foco = FocusNode();

  // Pedidos de ejemplo alineados con el guion del video.
  static const _sugerencias = [
    'Fuimos 3 a cenar, la cuenta fue \$112.75 y dejamos 10% de propina',
    'Buenas, ¿cómo funcionas?',
    'Divide \$70 entre 3 personas',
    'Somos 0 personas, la cuenta es \$30 con 10%',
    'La cuenta fue -\$35, somos 4 con 10% de propina',
  ];

  @override
  void dispose() {
    _controlador.dispose();
    _scroll.dispose();
    _foco.dispose();
    super.dispose();
  }

  Future<void> _enviar([String? texto]) async {
    final valor = texto ?? _controlador.text;
    if (valor.trim().isEmpty) return;
    _controlador.clear();
    await ref.read(chatProvider.notifier).enviar(valor);
    _foco.requestFocus();
  }

  void _bajar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(chatProvider);
    ref.listen(chatProvider, (_, _) => _bajar());
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: cs.primaryContainer,
              child: Icon(Icons.payments_outlined, color: cs.onPrimaryContainer, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cuentas Cabales',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    usarSimulado ? 'Modelo simulado (sin Firebase)' : 'Gemini · Firebase AI Logic',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ver la herramienta',
            icon: const Icon(Icons.build_circle_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TareasScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Nueva conversación',
            icon: const Icon(Icons.refresh),
            onPressed: estado.procesando ? null : () => ref.read(chatProvider.notifier).reiniciar(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Expanded(
                child: estado.mensajes.isEmpty
                    ? _Bienvenida(sugerencias: _sugerencias, onTap: _enviar)
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: estado.mensajes.length + (estado.procesando ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i == estado.mensajes.length) return const _Pensando();
                          return _BurbujaMensaje(mensaje: estado.mensajes[i]);
                        },
                      ),
              ),
              if (estado.mensajes.isNotEmpty && !estado.procesando)
                _ChipsSugerencias(sugerencias: _sugerencias, onTap: _enviar),
              _BarraEntrada(
                controlador: _controlador,
                foco: _foco,
                habilitado: !estado.procesando,
                onEnviar: _enviar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Bienvenida extends StatelessWidget {
  const _Bienvenida({required this.sugerencias, required this.onTap});

  final List<String> sugerencias;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),
        Icon(Icons.payments_outlined, size: 56, color: cs.primary),
        const SizedBox(height: 16),
        Text('¡Hagamos cuentas juntos!', textAlign: TextAlign.center, style: tt.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Cuéntame el total, cuántas personas son y el porcentaje de propina. '
          'Verás cuándo decido usar la herramienta dividir_cuenta, con qué argumentos '
          'y qué resultado devolvió la app.',
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in sugerencias)
              ActionChip(
                label: Text(s),
                avatar: const Icon(Icons.payments_outlined, size: 16),
                onPressed: () => onTap(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChipsSugerencias extends StatelessWidget {
  const _ChipsSugerencias({required this.sugerencias, required this.onTap});

  final List<String> sugerencias;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: sugerencias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ActionChip(
          label: Text(sugerencias[i], style: const TextStyle(fontSize: 12)),
          onPressed: () => onTap(sugerencias[i]),
        ),
      ),
    );
  }
}

class _BarraEntrada extends StatelessWidget {
  const _BarraEntrada({
    required this.controlador,
    required this.foco,
    required this.habilitado,
    required this.onEnviar,
  });

  final TextEditingController controlador;
  final FocusNode foco;
  final bool habilitado;
  final Future<void> Function([String?]) onEnviar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controlador,
              focusNode: foco,
              enabled: habilitado,
              autofocus: true,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onEnviar(),
              decoration: InputDecoration(
                hintText: habilitado ? 'Ej.: somos 3, gastamos \$45 y dejamos 10% de propina' : 'Cabal está pensando…',
                filled: true,
                fillColor: cs.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: cs.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: cs.outlineVariant),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Enviar',
            onPressed: habilitado ? () => onEnviar() : null,
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }
}

class _Pensando extends StatelessWidget {
  const _Pensando();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary)),
          const SizedBox(width: 10),
          Text('Cabal está pensando…', style: TextStyle(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _BurbujaMensaje extends StatelessWidget {
  const _BurbujaMensaje({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    switch (mensaje.tipo) {
      case TipoMensaje.usuario:
        return _Texto(mensaje: mensaje, deUsuario: true);
      case TipoMensaje.agente:
        return _Texto(mensaje: mensaje, deUsuario: false);
      case TipoMensaje.llamadaHerramienta:
      case TipoMensaje.resultadoHerramienta:
        return _TarjetaTraza(mensaje: mensaje);
      case TipoMensaje.aviso:
      case TipoMensaje.error:
        return _Aviso(mensaje: mensaje);
    }
  }
}

class _Texto extends StatelessWidget {
  const _Texto({required this.mensaje, required this.deUsuario});

  final MensajeChat mensaje;
  final bool deUsuario;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fondo = deUsuario ? cs.primary : cs.surface;
    final color = deUsuario ? cs.onPrimary : cs.onSurface;
    return Align(
      alignment: deUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: BoxDecoration(
            color: fondo,
            border: deUsuario ? null : Border.all(color: cs.outlineVariant),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(deUsuario ? 18 : 4),
              bottomRight: Radius.circular(deUsuario ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!deUsuario)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                child: Text('Cabal',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cs.primary)),
                ),
              SelectableText(mensaje.texto, style: TextStyle(color: color, height: 1.4)),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  formatearHora(mensaje.fecha),
                  style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de trazabilidad: decisión (nombre + argumentos) o resultado.
class _TarjetaTraza extends StatelessWidget {
  const _TarjetaTraza({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final esLlamada = mensaje.tipo == TipoMensaje.llamadaHerramienta;

    final Color acento;
    final Color fondo;
    final IconData icono;
    final String etiqueta;
    if (esLlamada) {
      acento = cs.primary;
      fondo = cs.primaryContainer.withValues(alpha: 0.55);
      icono = Icons.account_tree_outlined;
      etiqueta = 'DECISIÓN DEL AGENTE · LLAMADA A HERRAMIENTA';
    } else if (mensaje.esError) {
      acento = cs.error;
      fondo = cs.errorContainer.withValues(alpha: 0.5);
      icono = Icons.error_outline;
      etiqueta = 'RESULTADO · ERROR DEVUELTO AL MODELO';
    } else {
      acento = const Color(0xFF15803D);
      fondo = const Color(0xFFE8F5E9).withValues(alpha: 0.85);
      icono = Icons.check_circle_outline;
      etiqueta = 'RESULTADO · EJECUTADO POR LA APP';
    }

    final datos = mensaje.datos ?? const {};
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(12),
            border: Border(left: BorderSide(color: acento, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icono, size: 16, color: acento),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(etiqueta,
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: acento)),
                  ),
                  Text(formatearHora(mensaje.fecha),
                      style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: mensaje.herramienta ?? '',
                    style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  if (esLlamada)
                    TextSpan(
                      text: '(${datos.keys.join(', ')})',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 13, color: cs.onSurfaceVariant),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              Text(esLlamada ? 'Argumentos propuestos por el modelo:' : 'Respuesta enviada al modelo:',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: datos.isEmpty
                    ? const Text('(sin argumentos)', style: TextStyle(fontFamily: 'monospace', fontSize: 12))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final e in datos.entries)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1.5),
                              child: SelectableText.rich(
                                TextSpan(children: [
                                  TextSpan(
                                    text: '${e.key}: ',
                                    style: TextStyle(
                                        fontFamily: 'monospace', fontSize: 12, color: cs.onSurfaceVariant),
                                  ),
                                  TextSpan(
                                    text: '${e.value}',
                                    style: const TextStyle(
                                        fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ]),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = mensaje.esError ? cs.error : cs.secondary;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(mensaje.esError ? Icons.error_outline : Icons.info_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: SelectableText(mensaje.texto, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
