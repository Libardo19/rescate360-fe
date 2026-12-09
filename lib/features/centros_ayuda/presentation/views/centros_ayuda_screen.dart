import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../shared/widgets/etiqueta_estado.dart';
import '../../data/models/centro_ayuda_model.dart';
import '../../data/repositories/centros_ayuda_repository.dart';

/// Centros de ayuda (mockup 11): los activos del servidor, del más cercano al más lejano.
class CentrosAyudaScreen extends ConsumerStatefulWidget {
  const CentrosAyudaScreen({super.key});

  @override
  ConsumerState<CentrosAyudaScreen> createState() => _CentrosAyudaScreenState();
}

class _CentrosAyudaScreenState extends ConsumerState<CentrosAyudaScreen> {
  String _consulta = '';

  List<CentroAyudaModel> _filtrar(List<CentroAyudaModel> centros) {
    final q = _consulta.trim().toLowerCase();
    if (q.isEmpty) return centros;
    return centros.where((c) {
      return c.nombre.toLowerCase().contains(q) ||
          (c.direccion ?? '').toLowerCase().contains(q) ||
          c.tipoEtiqueta.toLowerCase().contains(q) ||
          (c.recursos ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final centros = ref.watch(centrosAyudaProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Centros de ayuda', style: AppTextStyles.h2),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                style: AppTextStyles.body,
                onChanged: (v) => setState(() => _consulta = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar centros de ayuda...',
                  prefixIcon: Icon(Icons.search, color: AppColors.textMuted),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(centrosAyudaProvider.future),
                child: centros.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _Mensaje(
                    texto: ApiException.desde(e).mensaje,
                    onReintentar: () => ref.invalidate(centrosAyudaProvider),
                  ),
                  data: (todos) {
                    if (todos.isEmpty) {
                      return const _Mensaje(texto: 'Todavía no hay centros de ayuda activos.');
                    }
                    final lista = _filtrar(todos);
                    if (lista.isEmpty) {
                      return const _Mensaje(texto: 'No encontramos centros con esa búsqueda');
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => _TarjetaCentro(centro: lista[i]),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaCentro extends StatelessWidget {
  final CentroAyudaModel centro;

  const _TarjetaCentro({required this.centro});

  @override
  Widget build(BuildContext context) {
    final c = centro;
    final linea = [
      if (c.distanciaTexto != null) c.distanciaTexto!,
      if (c.direccion != null && c.direccion!.isNotEmpty) c.direccion!,
    ].join(' · ');

    return InkWell(
      onTap: () => _verDetalle(context, c),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(c.icono, color: c.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.nombre,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (linea.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(linea, style: AppTextStyles.bodySecondary),
                  ],
                  const SizedBox(height: 6),
                  EtiquetaEstado(texto: c.tipoEtiqueta, color: c.color),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  void _verDetalle(BuildContext context, CentroAyudaModel c) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EtiquetaEstado(texto: c.tipoEtiqueta, color: c.color),
              const SizedBox(height: 10),
              Text(c.nombre, style: AppTextStyles.h2),
              if (c.direccion != null && c.direccion!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(c.direccion!, style: AppTextStyles.bodySecondary),
              ],
              if (c.distanciaTexto != null) ...[
                const SizedBox(height: 4),
                Text('A ${c.distanciaTexto} de ti', style: AppTextStyles.caption),
              ],
              const SizedBox(height: 16),
              const Text('Recursos disponibles', style: AppTextStyles.body),
              const SizedBox(height: 4),
              Text(
                (c.recursos == null || c.recursos!.isEmpty) ? 'Sin información por ahora.' : c.recursos!,
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${c.lat},${c.lng}'),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Cómo llegar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  final String texto;
  final VoidCallback? onReintentar;

  const _Mensaje({required this.texto, this.onReintentar});

  @override
  Widget build(BuildContext context) {
    // Dentro de un ListView para que el gesto de recargar también funcione aquí
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Text(texto, textAlign: TextAlign.center, style: AppTextStyles.bodySecondary),
        if (onReintentar != null) ...[
          const SizedBox(height: 12),
          Center(child: TextButton(onPressed: onReintentar, child: const Text('Reintentar'))),
        ],
      ],
    );
  }
}
