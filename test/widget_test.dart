import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medicion_visualizacion_viniles_ar/main.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/guard_status.dart';
import 'package:medicion_visualizacion_viniles_ar/shared/models/security_incident.dart';

import 'guardian_state_test.dart';

void main() {
  testWidgets('navega correctamente entre las tres pestañas principales', (
    WidgetTester tester,
  ) async {
    final repo = FakeGuardianRepository();
    await tester.pumpWidget(GuardianPocketApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Monitor de Guardia Anti-Carterista'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();
    expect(find.text('Historial de Incidentes'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Configuración y Calibración'), findsOneWidget);

    await tester.tap(find.text('Guardia'));
    await tester.pumpAndSettle();
    expect(find.text('Monitor de Guardia Anti-Carterista'), findsOneWidget);
  });

  testWidgets('filtra, busca, abre detalle y elimina un incidente en Historial', (
    WidgetTester tester,
  ) async {
    final repo = FakeGuardianRepository(
      initialIncidents: [
        SecurityIncident(
          id: 'inc-1',
          occurredAt: DateTime(2026, 12, 13, 18, 10),
          peakAccelerationMs2: 19.8,
          profileCode: 'crowded_transit',
          detectionMode: DetectionMode.fullFusion,
          outcome: IncidentOutcome.alarmTriggered,
          deviceLabel: 'Xiaomi 17T',
          notes: 'Tirón en estación',
        ),
        SecurityIncident(
          id: 'inc-2',
          occurredAt: DateTime(2026, 12, 13, 18, 25),
          peakAccelerationMs2: 15.1,
          profileCode: 'backpack',
          detectionMode: DetectionMode.accelerometerFallback,
          outcome: IncidentOutcome.falseAlarmCancelled,
          deviceLabel: 'Tecno 30C',
          notes: 'Desactivado con PIN',
        ),
      ],
    );

    await tester.pumpWidget(GuardianPocketApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Xiaomi 17T'), findsOneWidget);
    expect(find.text('Tecno 30C'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Falsa alarma'));
    await tester.pumpAndSettle();
    expect(find.text('Tecno 30C'), findsOneWidget);
    expect(find.text('Xiaomi 17T'), findsNothing);

    await tester.tap(find.text('Tecno 30C'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de incidente'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Eliminar registro'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Eliminar registro'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Historial de Incidentes'), findsOneWidget);
    expect(find.text('Tecno 30C'), findsNothing);
  });

  testWidgets('selecciona perfil, cambia PIN y ejecuta diagnóstico en Ajustes', (
    WidgetTester tester,
  ) async {
    final repo = FakeGuardianRepository();
    await tester.pumpWidget(GuardianPocketApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mochila'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil "Mochila" aplicado.'), findsOneWidget);

    final settingsScrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Cambiar PIN'),
      250,
      scrollable: settingsScrollable,
    );
    await tester.ensureVisible(find.text('Cambiar PIN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar PIN'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'PIN actual'),
      '1234',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nuevo PIN (4 dígitos)'),
      '9876',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Confirmar nuevo PIN'),
      '9876',
    );
    await tester.tap(find.text('Guardar PIN'));
    await tester.pumpAndSettle();

    expect(find.text('PIN de seguridad actualizado en Supabase.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Ejecutar diagnóstico de sensores'),
      250,
      scrollable: settingsScrollable,
    );
    await tester.ensureVisible(find.text('Ejecutar diagnóstico de sensores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ejecutar diagnóstico de sensores'));
    await tester.pumpAndSettle();

    expect(find.text('Fallback activo'), findsOneWidget);
  });
}
