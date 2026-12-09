import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rescate360/core/offline/mensaje_offline.dart';
import 'package:rescate360/core/offline/offline_queue.dart';
import 'package:rescate360/core/storage/secure_storage.dart';
import 'package:rescate360/features/sin_conexion/presentation/views/modo_sin_conexion_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = MensajeOffline.firmado(
    llave: 'prueba',
    uuidOrigen: '00000000-0000-4000-8000-000000000001',
    usuarioId: '00000000-0000-4000-8000-000000000002',
    tipo: 'reporte',
    lat: 10.46,
    lng: -73.25,
    reporte: const ReporteOffline(
      tipo: 'Inundación',
      descripcion: 'El agua cubre el puente.',
      direccion: 'Puente central',
    ),
  );

  test(
      'el historial conserva el reporte después de entregarlo y lo separa por cuenta',
      () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final cola = OfflineQueue(SecureStorage());
    final lote =
        await cola.agregarAjenos([original, original], miUsuarioId: 'B');
    expect(lote.single.saltos, 1);
    expect(await cola.guardarReportesRecibidos('B', lote), hasLength(1));
    await cola.quitar({original.uuidOrigen});
    final reabierta = OfflineQueue(SecureStorage());
    expect(await reabierta.ajenos(), isEmpty);
    expect((await reabierta.reportesRecibidos('B')).single.toJson(),
        original.conUnSaltoMas().toJson());
    expect(await reabierta.guardarReportesRecibidos('B', lote), isEmpty);
    expect(await reabierta.reportesRecibidos('C'), isEmpty);
  });

  testWidgets('el segundo receptor ve los datos del incidente y sus dos saltos',
      (tester) async {
    final recibido = original.conUnSaltoMas().conUnSaltoMas();
    await tester.pumpWidget(ProviderScope(overrides: [
      posicionReceptorProvider.overrideWith((ref) => Stream.value((lat: 10.461, lng: -73.25))),
    ], child: MaterialApp(
        home: Scaffold(
      body: SingleChildScrollView(child: DetalleReporteBluetooth(mensaje: recibido)),
    ))));
    await tester.pumpAndSettle();
    for (final campo in [
      'INUNDACIÓN',
      'El agua cubre el puente.',
      'Puente central',
      '10.46, -73.25',
      '111 m',
      'Saltos: 2'
    ]) {
      expect(find.textContaining(campo), findsOneWidget);
    }
  });
}
