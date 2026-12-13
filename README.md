# VINYLPRO — Medición, Visualización y Cotización de Viniles con AR

Aplicación móvil en **Flutter y Dart** dirigida a trabajadores de negocios de impresión e instalación de viniles publicitarios y decorativos. Integra medición de superficies con realidad aumentada (ARCore), proyección previa de diseños sobre espacios reales, cotización técnica basada en aprovechamiento de rollos e historial de proyectos almacenado en Supabase.

## Integrantes y Aportes

| Integrante | Responsabilidad Principal | Evidencia (Archivos / Commits) |
|---|---|---|
| Integrante 1 (Compañero) | Pantalla 1: Medición de superficies con ARCore, proyección de viniles y captura de evidencia | `lib/features/ar_measurement/` |
| Integrante 2 | Pantalla 2 (Cotizador técnico) y Pantalla 3 (Historial de proyectos + Supabase) | `lib/features/quoter/`, `lib/features/projects_history/` |

## Problema y Propuesta de Valor

Actualmente, la medición de superficies para viniles se realiza de forma manual con cinta métrica, los cálculos de aprovechamiento de rollos se hacen en hojas separadas y el cliente no puede visualizar cómo quedará instalado el diseño antes de imprimirlo.

**VINYLPRO** unifica estos tres pasos en una sola aplicación Android:
1. Mide superficies verticales mediante cámara y realidad aumentada asistida.
2. Proyecta diseños de viniles desde la galería sobre la superficie real y captura evidencia.
3. Calcula automáticamente el área, desperdicio, metros lineales según ancho de rollo y costo total, guardando el proyecto en la nube.

## Funcionalidades Principales

- **Medición y proyección AR:** Detección de superficies verticales, marcado y corrección manual de esquinas, etiquetas de dimensiones, cálculo de área, selección de viniles desde galería y captura de evidencia.
- **Cotizador técnico:** Selección de materiales (vinilo mate, brillante, microperforado, papel tapiz), configuración de precio por m², ancho de rollo y porcentaje de desperdicio, desglose matemático y costo total estimado.
- **Historial de proyectos:** Almacenamiento en Supabase (base de datos + Storage), búsqueda, filtros por estado, vista de detalle y eliminación de proyectos.

## Arquitectura del Proyecto

Arquitectura **Feature-First** con separación de responsabilidades entre interfaz, lógica de negocio y servicios:

```text
lib/
├── main.dart
├── app/
│   └── app_shell.dart
├── core/
│   ├── theme/
│   └── widgets/
├── shared/
│   ├── models/
│   └── state/
└── features/
    ├── ar_measurement/
    ├── quoter/
    └── projects_history/
```

- **Gestión de estado compartida:** `VinylProState` (`ChangeNotifier`) expuesto mediante `VinylProScope` (`InheritedNotifier`) para transferir el modelo `MeasurementResult` desde la pantalla AR hacia el cotizador sin acoplamiento directo.
- **Diseño UI/UX (Figma):** [VINYLPRO — Diseño UI/UX (Android)](https://www.figma.com/design/wcz76mxButbDttcbroa4Ha)

## Tecnologías, APIs y Sensores

- **Flutter / Dart** (Android)
- **ARCore + Cámara + Galería** (medición y visualización AR)
- **Supabase** (PostgreSQL + Storage para proyectos e imágenes de evidencia)

## Instalación y Ejecución

```bash
flutter pub get
flutter run
```

Para variables sensibles (credenciales de Supabase), se utilizarán parámetros en tiempo de ejecución (`--dart-define`) sin almacenar llaves privadas en el repositorio.

## Decisiones Técnicas

1. **Arquitectura Feature-First con contratos compartidos:** Permite trabajar en paralelo en ramas separadas (`feature/ar-measurement` y `feature/quoter-history`) minimizando conflictos de merge.
2. **Estado compartido con `ChangeNotifier` + `InheritedNotifier`:** Solución nativa de Flutter sin dependencias externas adicionales, fácil de mantener y auditar.
3. **Medición AR asistida (esquinas manuales):** Prioriza precisión práctica en campo y viabilidad en dispositivos Android con ARCore frente a segmentación automática compleja.

## Pruebas y Validación

| # | Tipo | Escenario | Entrada | Resultado Esperado | Resultado Observado |
|---|---|---|---|---|---|
| 1 | Normal | Navegación entre pantallas base | Tocar tabs Medición, Cotizador e Historial | Renderiza cada pantalla manteniendo estado | Aprobado (`flutter test`) |
| 2 | Normal | Pendiente (Medición AR) | | | |
| 3 | Normal | Pendiente (Cotización y guardado) | | | |
| 4 | Error | Pendiente (Permiso cámara / sin superficie AR) | | | |
| 5 | Error | Pendiente (Error de red o datos inválidos) | | | |

## Uso Responsable de Inteligencia Artificial

| Consulta o problema | Evaluación | Decisión | Validación |
|---|---|---|---|
| Diseño UI/UX en Figma y estructura base de carpetas en Flutter | Se revisó la coherencia entre el sistema visual y la división de trabajo en parejas | Se adoptó arquitectura Feature-First con estado nativo (`ChangeNotifier`) y contratos en `lib/shared/` | Validado con `flutter analyze` y `flutter test` |

## Limitaciones y Mejoras Futuras

- Las mediciones obtenidas mediante AR son estimaciones asistidas y requieren verificación física previa a corte e impresión definitiva.
- Mejoras futuras: detección automática de superficies con IA, exportación directa de cotizaciones en PDF y soporte multiplataforma para iOS (ARKit).

## Entregables Finales

- **APK instalable:** *(Enlazar publicación en GitHub Releases)*
- **Video demostrativo (3–5 min):** *(Enlazar video aquí)*
