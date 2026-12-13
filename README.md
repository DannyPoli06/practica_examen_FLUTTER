# GuardianPocket — Alerta Anti-Carterista con Fusión de Sensores

Aplicación móvil en **Flutter y Dart** enfocada en seguridad personal en transporte público y aglomeraciones. Combina la lectura del **sensor de proximidad** y el **acelerómetro** mediante una máquina de estados y fusión temporal bidireccional para detectar extracciones bruscas del bolsillo o mochila, disparando alerta sonora por canal de alarma, parpadeo del flash LED y registro de incidentes en **Supabase**.

## Integrantes y Aportes

| Integrante | Responsabilidad Principal | Evidencia (Archivos / Commits) |
|---|---|---|
| Integrante 1 Daniel Diaz | Pantalla 1: Guardia activa, fusión de sensores (acelerómetro + proximidad), sirena/flash LED y unificación final | `lib/features/pocket_guard/` |
| Integrante 2 Mateo Barba | Pantalla 2 (Historial de incidentes + Supabase), Pantalla 3 (Configuración, calibración, PIN y diagnóstico) y arquitectura base | `lib/features/incidents_history/`, `lib/features/settings_calibration/`, `lib/shared/` |

## Problema y Propuesta de Valor

En transporte público lleno o aglomeraciones, alguien puede extraer un teléfono del bolsillo o mochila sin que el usuario lo advierta a tiempo.

**GuardianPocket** resuelve este escenario en tres módulos integrados:
1. **Guardia Activa (Modo Bolsillo):** Verifica que el teléfono esté cubierto dentro del bolsillo y monitorea en paralelo el acelerómetro (con filtro pasa-altos EMA para descontar gravedad) y la proximidad. Si detecta un tirón brusco combinado con la salida del bolsillo dentro de `1.5 s` y no se ingresa el PIN en `3 s`, activa la sirena y el flash LED.
2. **Historial de Incidentes:** Almacena cada alerta disparada, falsa alarma cancelada o activación SOS en Supabase, con filtros, búsqueda, vista de detalle y reclasificación.
3. **Configuración y Calibración:** Permite ajustar perfiles de sensibilidad (Transporte lleno, Caminata normal, Mochila, Personalizado), cambiar el PIN de 4 dígitos, activar/desactivar actuadores y diagnosticar sensores.

## Arquitectura del Proyecto

Arquitectura **Feature-First** con separación entre interfaz, lógica de negocio y servicios:

```text
lib/
├── main.dart
├── app/
│   └── app_shell.dart
├── core/
│   ├── theme/
│   └── widgets/
├── shared/
│   ├── data/
│   ├── models/
│   └── state/
└── features/
    ├── pocket_guard/
    ├── incidents_history/
    └── settings_calibration/
```

- **Estado compartido:** `GuardianState` (`ChangeNotifier`) expuesto mediante `GuardianScope` (`InheritedNotifier`) para coordinar el estado de guardia, configuración calibrada, validación de PIN, registro de incidentes y callbacks de diagnóstico entre las tres pantallas.

## Tecnologías, APIs y Sensores

- **Flutter / Dart** (Android)
- **Acelerómetro (`sensors_plus`) + Proximidad (`proximity_sensor`)** con fallback automático a modo solo acelerómetro
- **Flash LED (`torch_light`), Sirena (`audioplayers`), Wakelock (`wakelock_plus`)**
- **Supabase** (PostgreSQL REST mediante `http`)

## Instalación y Ejecución

```bash
flutter pub get
flutter run
```

## Decisiones Técnicas

1. **Pivote desde ARCore (VINYLPRO) hacia fusión de sensores (GuardianPocket):** Inicialmente se planteó medición de superficies con realidad aumentada (ARCore), pero se descartó tras comprobar inestabilidad de detección de planos verticales en paredes lisas/vidrios y alta fricción de compatibilidad de plugins AR en Flutter. La fusión de acelerómetro y proximidad ofrece mayor confiabilidad en dispositivos reales (Xiaomi 17T y Tecno Spark 30C) y una regla de negocio demostrable.
2. **Acelerómetro con filtro pasa-altos EMA en lugar de acelerómetro lineal virtual:** Garantiza funcionamiento consistente incluso en dispositivos gama de entrada sin giroscopio físico.
3. **Fallback automático de sensor de proximidad y arquitectura Feature-First:** Permite degradar a modo solo acelerómetro si el sensor de proximidad no responde y facilita el desarrollo paralelo en ramas separadas (`feature/guard-sensors` y `feature/history-settings`).

## Pruebas y Validación

| # | Tipo | Escenario | Entrada | Resultado Esperado | Resultado Observado |
|---|---|---|---|---|---|
| 1 | Normal | Navegación entre pantallas base | Tocar tabs Guardia, Historial y Ajustes | Renderiza cada pantalla manteniendo estado | Aprobado (`flutter test`) |
| 2 | Normal | Pendiente (Bolsillo real + alarma) | | | |
| 3 | Normal | Pendiente (Desactivación con PIN y calibración) | | | |
| 4 | Error | Pendiente (Armado fuera del bolsillo) | | | |
| 5 | Error | Pendiente (Fallo de permiso flash / fallback proximidad) | | | |

## Uso Responsable de Inteligencia Artificial

| Consulta o problema | Evaluación | Decisión | Validación |
|---|---|---|---|
| Evaluación técnica del pivote ARCore hacia fusión de sensores y contratos compartidos | Se analizaron riesgos de hardware en Xiaomi 17T y Tecno Spark 30C (giroscopio y proximidad virtual) | Se definió arquitectura Feature-First con filtro EMA, fusión temporal bidireccional y estado `GuardianScope` | Validado con `flutter analyze` y `flutter test` |

## Limitaciones y Mejoras Futuras

- Para evitar que Android suspenda los streams de sensores con la pantalla bloqueada en MIUI/HyperOS y HiOS, el modo bolsillo emplea `wakelock_plus` junto a una vista oscura anti-toques.
- Mejoras futuras: servicio en primer plano nativo para operación con pantalla apagada, notificación remota a contacto de confianza y exportación de reportes.

## Entregables Finales

- **APK instalable:**
- **Video demostrativo (3–5 min):**
