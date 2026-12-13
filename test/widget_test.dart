import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/main.dart';

void main() {
  testWidgets('navega correctamente entre las tres pestañas principales', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GuardianPocketApp());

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
}
