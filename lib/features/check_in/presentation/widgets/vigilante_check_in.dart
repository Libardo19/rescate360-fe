import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/offline/mensaje_offline.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../sin_conexion/presentation/views/modo_sin_conexion_screen.dart';
import '../../../sin_conexion/presentation/viewmodels/sin_conexion_viewmodel.dart';
import '../../../sismos/presentation/views/alerta_sismo_screen.dart';
import '../viewmodels/check_in_viewmodel.dart';
import '../views/estas_bien_screen.dart';

/// Envuelve la pantalla principal: consulta el "¿Estás bien?" cada minuto mientras la app está
/// abierta y, si aparece uno pendiente, abre la pantalla completa (una sola vez por check-in).
/// Al arrancar también inicia el modo sin conexión.
class VigilanteCheckIn extends ConsumerStatefulWidget {
  final Widget child;

  const VigilanteCheckIn({super.key, required this.child});

  @override
  ConsumerState<VigilanteCheckIn> createState() => _VigilanteCheckInState();
}

class _VigilanteCheckInState extends ConsumerState<VigilanteCheckIn>
    with WidgetsBindingObserver {
  String? _mostrado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      ref.read(checkInProvider.notifier).iniciar();
      // También arranca el modo sin conexión: guarda la llave offline y entrega lo que haya en cola
      ref.read(sinConexionProvider.notifier).iniciar();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    final vm = ref.read(checkInProvider.notifier);
    if (estado == AppLifecycleState.resumed) {
      vm.iniciar();
    } else {
      vm.detener();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _mostrarReportes(List<MensajeOffline> mensajes) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
          child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          const Text('Reporte recibido por Bluetooth',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final mensaje in mensajes)
            DetalleReporteBluetooth(mensaje: mensaje),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final receptor =
        ref.watch(authViewModelProvider.select((s) => s.usuario?.id));
    if (receptor != null) {
      ref.listen(loteReportesBluetoothProvider(receptor), (_, actual) {
        actual.whenData((mensajes) {
          if (mensajes.isEmpty) return;
          if (!mounted ||
              ref.read(authViewModelProvider).usuario?.id != receptor) {
            return;
          }
          final primero = mensajes.first.reporte!;
          final titulo = mensajes.length == 1
              ? 'Reporte por Bluetooth: ${primero.tipo}'
              : '${mensajes.length} reportes por Bluetooth';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            duration: const Duration(seconds: 8),
            content: Text('$titulo\n${primero.descripcion}',
                maxLines: 3, overflow: TextOverflow.ellipsis),
            action: SnackBarAction(
                label: 'Ver detalle',
                onPressed: () => _mostrarReportes(mensajes)),
          ));
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _mostrarReportes(mensajes);
          });
        });
      });
    }
    ref.listen(checkInProvider, (_, actual) {
      if (actual == null || !actual.pendiente || actual.id == _mostrado) return;
      _mostrado = actual.id;
      // La alerta SOS del sismo ya permite responderlo: no se abre otra pantalla encima
      if (AlertaSismoScreen.abierta) return;
      Navigator.of(context).push(
        MaterialPageRoute(
            fullscreenDialog: true, builder: (_) => const EstasBienScreen()),
      );
    });
    return widget.child;
  }
}
