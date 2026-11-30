import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/endpoints.dart';
import '../models/centro_ayuda_model.dart';

class CentrosAyudaRepository {
  CentrosAyudaRepository(this._api);

  final ApiClient _api;

  /// Centros activos. Con la posición del usuario el backend los ordena por cercanía y trae la distancia.
  Future<List<CentroAyudaModel>> listar({({double lat, double lng})? cerca}) async {
    final pagina = await _api.get<Map<String, dynamic>>(Endpoints.centrosAyuda, query: {
      'por_pagina': 100,
      'estado': 'activo',
      if (cerca != null) ...{'lat': cerca.lat, 'lng': cerca.lng},
    });
    final centros = [
      for (final c in (pagina['items'] as List).cast<Map<String, dynamic>>()) CentroAyudaModel.fromJson(c),
    ];
    if (cerca != null) {
      centros.sort((a, b) => (a.distanciaM ?? double.infinity).compareTo(b.distanciaM ?? double.infinity));
    }
    return centros;
  }
}

final centrosAyudaRepositoryProvider = Provider<CentrosAyudaRepository>((ref) {
  return CentrosAyudaRepository(ref.watch(apiClientProvider));
});

/// Lista de la pantalla de centros. Sin GPS igual se muestran, solo que sin distancia.
final centrosAyudaProvider = FutureProvider.autoDispose<List<CentroAyudaModel>>((ref) async {
  ({double lat, double lng})? posicion;
  try {
    posicion = await ref.read(locationServiceProvider).ubicacionActual();
  } catch (_) {
    posicion = null;
  }
  return ref.watch(centrosAyudaRepositoryProvider).listar(cerca: posicion);
});
