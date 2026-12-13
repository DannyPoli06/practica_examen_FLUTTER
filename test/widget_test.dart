import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/main.dart';

void main() {
  testWidgets('navega correctamente entre las tres pestañas principales', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const VinylProApp());

    expect(find.text('Vista de Medición y Proyección AR'), findsOneWidget);

    await tester.tap(find.text('Cotizador'));
    await tester.pumpAndSettle();
    expect(find.text('Cotizador Técnico de Viniles'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();
    expect(find.text('Historial de Proyectos'), findsOneWidget);

    await tester.tap(find.text('Medición'));
    await tester.pumpAndSettle();
    expect(find.text('Vista de Medición y Proyección AR'), findsOneWidget);
  });
}
