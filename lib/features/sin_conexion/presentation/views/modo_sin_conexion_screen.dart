import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/location/location_service.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../core/offline/mensaje_offline.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../viewmodels/sin_conexion_viewmodel.dart';

/// Modo sin conexión: relevo por Bluetooth y cola de mensajes que esperan internet.
class ModoSinConexionScreen extends ConsumerWidget {
  const ModoSinConexionScreen({super.key});

  Future<void> _cambiarRelevo(
      BuildContext context, WidgetRef ref, bool activar) async {
    final vm = ref.read(sinConexionProvider.notifier);
    if (!activar) {
      await vm.desactivarRelevo();
      return;
    }
    final error = await vm.activarRelevo();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(sinConexionProvider);
    final receptor =
        ref.watch(authViewModelProvider.select((s) => s.usuario?.id));
    final historial = receptor == null
        ? null
        : ref.watch(historialBluetoothProvider(receptor));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          title: const Text('Modo sin conexión', style: AppTextStyles.h2),
          centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text(
              'Si no tienes internet, tu SOS, tus reportes de incidente (sin fotos) o tu respuesta a '
              '"¿Estás bien?" se guardan firmados en el teléfono '
              'y pasan por Bluetooth a otros teléfonos cercanos con RESCATE360. El primero que tenga '
              'internet los entrega, aunque no sean suyos.',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: estado.relevoActivo,
              activeThumbColor: AppColors.primary,
              title: const Text('Ayudar a pasar mensajes por Bluetooth',
                  style: AppTextStyles.body),
              subtitle: const Text(
                'Mientras esté activo, el teléfono busca a otros cercanos. Gasta batería.',
                style: AppTextStyles.caption,
              ),
              onChanged: (valor) => _cambiarRelevo(context, ref, valor),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(estado.enlace.mensaje, style: AppTextStyles.body),
                  const SizedBox(height: 10),
                  Text('Teléfonos encontrados: ${estado.enlace.encontrados}',
                      style: AppTextStyles.caption),
                  Text('Teléfonos conectados: ${estado.enlace.conectados}',
                      style: AppTextStyles.caption),
                  Text(
                      'Mensajes nuevos recibidos en esta sesión: ${estado.enlace.recibidos}',
                      style: AppTextStyles.caption),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.outbox_outlined,
                    color: AppColors.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Mensajes esperando internet: ${estado.enCola}',
                      style: AppTextStyles.body),
                ),
              ],
            ),
            if (historial != null)
              historial.when(
                data: (mensajes) => mensajes.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          const Text('Reportes recibidos por Bluetooth',
                              style: AppTextStyles.h2),
                          for (final m in mensajes)
                            DetalleReporteBluetooth(mensaje: m),
                        ],
                      ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) =>
                    const Text('No se pudo leer el historial de reportes.'),
              ),
            if (estado.aviso != null) ...[
              const SizedBox(height: 8),
              Text(estado.aviso!, style: AppTextStyles.caption),
            ],
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Entregar ahora',
              icon: Icons.sync,
              outlined: true,
              onPressed: () async {
                final resultado =
                    await ref.read(sinConexionProvider.notifier).sincronizar();
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(resultado)));
                }
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'En ambos celulares enciende Bluetooth, Wi-Fi y ubicación/GPS. '
              'El Wi-Fi puede quedar encendido sin conexión a internet. '
              'Usa cuentas distintas y mantén el relevo activo en los dos.',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Prueba de concepto: funciona solo entre teléfonos Android, a unos 10-100 m por salto, y los '
              'teléfonos intermedios deben tener la app abierta con este modo activo.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}

final posicionReceptorProvider = StreamProvider.autoDispose(
    (ref) => ref.watch(locationServiceProvider).seguir(metros: 5));

class DetalleReporteBluetooth extends ConsumerWidget {
  const DetalleReporteBluetooth({super.key, required this.mensaje});

  final MensajeOffline mensaje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporte = mensaje.reporte!;
    final posicion = ref.watch(posicionReceptorProvider);
    final fecha = DateTime.parse(mensaje.generadoEn).toLocal();
    final formato = MaterialLocalizations.of(context);
    final dia = formato.formatMediumDate(fecha);
    final hora = formato.formatTimeOfDay(TimeOfDay.fromDateTime(fecha));
    return Card(
      margin: const EdgeInsets.only(top: 10),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.surfaceBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bluetooth, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(reporte.tipo.toUpperCase(),
                        style: AppTextStyles.body
                            .copyWith(fontWeight: FontWeight.w700))),
                Text('$dia $hora', style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: 8),
            Text(reporte.descripcion, style: AppTextStyles.body),
            if (reporte.direccion?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text('Dirección: ${reporte.direccion}',
                  style: AppTextStyles.caption),
            ],
            const SizedBox(height: 6),
            Text('Ubicación: ${mensaje.lat}, ${mensaje.lng}',
                style: AppTextStyles.caption),
            const SizedBox(height: 4),
            posicion.when(
              data: (p) {
                final metros = Geolocator.distanceBetween(
                    p.lat, p.lng, mensaje.lat, mensaje.lng);
                return Text(
                    'Distancia aprox.: ${metros.round()} m (línea recta)',
                    style: AppTextStyles.caption);
              },
              loading: () => const Text('Calculando distancia con GPS…',
                  style: AppTextStyles.caption),
              error: (_, __) => Row(
                children: [
                  const Expanded(
                    child: Text('Distancia no disponible (revisa GPS/permisos).',
                        style: AppTextStyles.caption),
                  ),
                  IconButton(
                    tooltip: 'Reintentar',
                    icon: const Icon(Icons.my_location, size: 18),
                    onPressed: () => ref.invalidate(posicionReceptorProvider),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text('Saltos: ${mensaje.saltos}', style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
