import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../data/repositories/perfil_repository.dart';
import '../viewmodels/perfil_viewmodel.dart';

bool _preguntando = false;

/// Si el usuario nunca decidió si comparte su ubicación, se lo pregunta una vez.
/// Sin esa autorización (Ley 1581) no recibe las alertas de su zona ni la alerta SOS de un sismo cercano.
/// La respuesta se guarda en el servidor y se puede cambiar en Más > Mis datos.
Future<void> preguntarUbicacionSiHaceFalta(BuildContext context, WidgetRef ref) async {
  if (_preguntando) return;
  _preguntando = true;
  try {
    final bool? decision;
    try {
      decision = await ref.read(perfilRepositoryProvider).autorizaUbicacion();
    } catch (_) {
      return; // sin red: se pregunta la próxima vez que entre
    }
    if (decision != null || !context.mounted) return;

    final acepta = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.share_location_outlined, color: AppColors.primary, size: 36),
        title: const Text('¿Recibir alertas de tu zona?', textAlign: TextAlign.center),
        content: const Text(
          'Para avisarte de emergencias y sismos cerca de ti necesitamos usar tu ubicación. '
          'Solo se usa para eso y puedes retirarla cuando quieras en Más > Mis datos.',
          style: AppTextStyles.bodySecondary,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Ahora no')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sí, compartir')),
        ],
      ),
    );
    if (acepta == null || !context.mounted) return;
    final error = await ref.read(perfilViewModelProvider).autorizarUbicacion(acepta);
    if (!context.mounted) return;
    final mensaje = error ??
        (acepta ? 'Listo: recibirás las alertas de tu zona.' : 'Puedes activarlo cuando quieras en Más > Mis datos.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  } finally {
    _preguntando = false;
  }
}
