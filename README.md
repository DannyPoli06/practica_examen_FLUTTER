# GuardianPocket — Alerta Anti-Carterista

Aplicación móvil hecha en **Flutter y Dart para Android** pensada para ayudarte a cuidar el teléfono cuando vas en bus, trole, metro o lugares con mucha gente. La idea es simple: activas la guardia, metes el celular al bolsillo o mochila y la app combina el **acelerómetro** con el **sensor de proximidad** para detectar si alguien te lo jala de golpe. Si pasa eso y no ingresas tu PIN en pocos segundos, suena una alarma fuerte por el canal de alarma del sistema, parpadea el flash LED y el incidente se guarda en **Supabase**.

---

## Integrantes y Aportes

| Integrante | Usuario GitHub | Funcionalidades implementadas | Decisiones / Pruebas / Archivos clave | Commits asociados |
| --- | --- | --- | --- | --- |
| **Daniel Diaz** | `DannyPoli06` | Pantalla 1 (Guardia Activa), fusión temporal de acelerómetro EMA + proximidad con fallback, actuadores (sirena en canal de alarma, flash LED y wakelock), pantalla oscura anti-toques, teclado PIN, servicio nativo Android en segundo plano (`PocketGuardForegroundService`) para funcionar con pantalla apagada, integración final en `main`, release APK y corrección de tests tras el merge. | `lib/features/pocket_guard/`, `android/app/src/main/kotlin/.../PocketGuardForegroundService.kt`, `MainActivity.kt`, `assets/audio/alerta_sonido.mp3`, `test/features/pocket_guard/`. Decisión de servicio foreground nativo y pivote desde ARCore. | `5b3a9ca`, `4a78f9d`, `784e635`, `f6eab0e`, `02c5ea3`, `e4c6791`, `f29182f`, `efb0147`, `8911101`, `fb5a9c8`, `c46d49c`, `8936e55`, `cdd1663` |
| **Mateo Barba** | `alexbarba2753` | Estructura base de GuardianPocket, navegación con 3 pestañas, widgets reutilizables, esquema SQL y repositorio REST con Supabase, estado compartido (`GuardianState`), Pantalla 2 (Historial de Incidentes con filtros, búsqueda, detalle y reclasificación) y Pantalla 3 (Configuración, perfiles de sensibilidad, cambio de PIN y diagnóstico de sensores). | `lib/shared/`, `lib/core/`, `lib/features/incidents_history/`, `lib/features/settings_calibration/`, `docs/supabase_schema.sql`, `test/features/incidents_history/`, `test/features/settings_calibration/`. Diseño de persistencia en Supabase y perfiles calibrables. | `bf057d0`, `a090194`, `d7890ce`, `18f9af0`, `bf235e4`, `531b7f9`, `087cff7`, `3cb4797`, `3545fc7`, `d109cf7`, `d01d578`, `bc00f28` |

---

## Análisis del Problema, Objetivos y Alternativas

### Problema
En transporte público lleno o aglomeraciones es bastante común que alguien saque el celular del bolsillo o la mochila sin que uno se dé cuenta hasta que ya es tarde. Muchas apps de seguridad dependen de que tú mismo presiones un botón de pánico cuando ya ocurrió el robo, o usan únicamente GPS para rastrear el teléfono después, cuando ya se lo llevaron o lo apagaron.

### Objetivos
- Detectar de forma temprana la extracción brusca del teléfono desde el bolsillo o mochila combinando sensores reales del celular.
- Mantener la vigilancia activa incluso si el usuario apaga la pantalla o minimiza la app.
- Reducir falsas alarmas mediante un tiempo de gracia corto (3 segundos por defecto) y cancelación con PIN de 4 dígitos.
- Guardar cada evento en la nube (Supabase) para consultar estadísticas, revisar falsas alarmas y ajustar la sensibilidad según el uso diario.

### Comparación de alternativas evaluadas

| Alternativa | Ventajas | Desventajas | Decisión |
| --- | --- | --- | --- |
| **1. App inicial con ARCore (VINYLPRO)** | Visualmente llamativa para medir superficies y proyectar viniles. | El tracking de planos verticales fallaba mucho en paredes lisas y vidrios, y daba problemas de cámara en Xiaomi HyperOS, poniendo en riesgo la entrega. | **Descartada** (se decidió pivotar a GuardianPocket). |
| **2. Alarma solo con botón SOS o solo acelerómetro** | Muy fácil de programar y sin depender del sensor de proximidad. | El botón SOS no sirve si no te das cuenta del robo; y usar solo acelerómetro dispara demasiadas falsas alarmas al caminar, correr o subir gradas. | **Descartada** (se dejó el botón SOS como complemento y el modo solo acelerómetro solo como fallback de emergencia). |
| **3. Fusión temporal Acelerómetro EMA + Proximidad + Servicio Foreground (Elegida)** | Reduce muchísimo las falsas alarmas porque exige que el celular pase de cubierto a descubierto junto con un tirón en una ventana de 1.5 s, y funciona incluso con la pantalla apagada. | Requiere manejar permisos de Android, notificaciones de servicio activo y un fallback para teléfonos donde el sensor de proximidad tarde en responder. | **Elegida** por estabilidad y funcionamiento real en ambos celulares del equipo. |

---

## Funcionalidades Principales

1. **Pantalla 1 — Guardia Activa (`lib/features/pocket_guard/`):**
   - Cuenta regresiva de armado (3 s) validando que el teléfono esté dentro del bolsillo/mochila antes de armar.
   - Lectura en vivo del acelerómetro con filtro pasa-altos EMA y sensor de proximidad.
   - Fusión bidireccional: detecta si primero hay tirón y luego se descubre el sensor, o al revés, dentro de `1.5 s`.
   - Vigilancia en segundo plano y con pantalla apagada usando servicio nativo Android (`PocketGuardForegroundService`) + `PARTIAL_WAKE_LOCK` + pantalla de desbloqueo con PIN (`FullScreenIntent`).
   - Pantalla negra anti-toques opcional (`PocketDarkOverlay`), sirena por canal de alarma (`USAGE_ALARM`), parpadeo de flash LED cada 300 ms y botón **SOS Manual**.
2. **Pantalla 2 — Historial de Incidentes (`lib/features/incidents_history/`):**
   - Listado sincronizado con Supabase, tarjetas de resumen (total, alarmas, falsas alarmas, SOS), filtros por tipo, búsqueda y detalle editable para reclasificar un incidente o agregar notas.
3. **Pantalla 3 — Configuración y Calibración (`lib/features/settings_calibration/`):**
   - Tres perfiles de sensibilidad (*Bus / Metro*, *Caminata*, *Mochila*), toggles de sirena/flash/vibración/pantalla oscura, cambio de PIN persistido en Supabase y botones de diagnóstico real de sensores, sirena y flash.

---

## Arquitectura del Proyecto

```text
lib/
├── main.dart                               # Punto de entrada y carga de GuardianScope
├── app/
│   ├── app.dart                            # MaterialApp y tema global
│   └── app_shell.dart                      # Navegación inferior entre las 3 pantallas
├── core/
│   ├── theme/                              # Colores, tipografía y espaciados
│   └── widgets/                            # Encabezados, cards de estado y banners de error
├── shared/
│   ├── config/supabase_config.dart         # URL y clave pública de Supabase
│   ├── models/                             # AlertSettings, SecurityIncident, SensorDiagnostics, enums
│   ├── services/supabase_guardian_repository.dart
│   └── state/                              # GuardianState y GuardianScope (InheritedNotifier)
└── features/
    ├── pocket_guard/                       # Pantalla 1: servicios, lógica, widgets y página
    ├── incidents_history/                  # Pantalla 2: historial, filtros y detalle
    └── settings_calibration/               # Pantalla 3: perfiles, PIN y diagnóstico

android/app/src/main/kotlin/.../
├── MainActivity.kt                         # MethodChannel/EventChannel y flags de pantalla bloqueada
└── PocketGuardForegroundService.kt         # Servicio foreground nativo para sensores y alarma con pantalla apagada
```

```mermaid
flowchart TD
    UI["Pantallas Flutter\n1. Guardia Activa | 2. Historial | 3. Configuración"]
    SCOPE["GuardianScope / GuardianState\nEstado compartido + callbacks de diagnóstico"]
    CTRL["PocketGuardController\nMáquina de estados y fusión temporal"]
    FG["PocketGuardForegroundService (Kotlin)\nPARTIAL_WAKE_LOCK + SensorManager + FullScreenIntent"]
    SENS["Sensores del teléfono\nAcelerómetro EMA + Proximidad"]
    ACT["Actuadores\nSirena USAGE_ALARM + Flash LED + Wakelock"]
    SUPA["Supabase PostgreSQL (REST)\nsensitivity_profiles | guard_settings | security_incidents"]

    UI <--> SCOPE
    UI <--> CTRL
    CTRL <--> SCOPE
    CTRL <--> FG
    CTRL --> SENS
    CTRL --> ACT
    FG --> SENS
    FG --> ACT
    SCOPE <--> SUPA
```

---

## Tecnologías, APIs y Sensores

- **Framework y Lenguaje:** Flutter `3.50.3`, Dart `3.14.3` (`package:material_ui/material_ui.dart`) y Kotlin (nativo Android).
- **Sensores y Hardware:** `sensors_plus` (acelerómetro), `proximity_sensor` (proximidad), `torch_light` (flash LED), `audioplayers` (audio en canal de alarma `alerta_sonido.mp3`), `wakelock_plus`.
- **Android Nativo:** `SensorManager`, `PowerManager.PARTIAL_WAKE_LOCK`, `ForegroundService` (`specialUse`), `MediaPlayer` (`AudioAttributes.USAGE_ALARM`), `CameraManager` y `FullScreenIntent`.
- **Backend:** Supabase PostgreSQL vía API REST con `package:http` (esquema en `docs/supabase_schema.sql`).
- **Dispositivos físicos de prueba:** Xiaomi 17T (HyperOS) y Tecno Spark 30C (HiOS).

---

## Instalación y Ejecución

1. Clona el repositorio y entra a la carpeta del proyecto:
   ```bash
   git clone https://github.com/DannyPoli06/practica_examen_FLUTTER.git
   cd practica_examen_FLUTTER
   ```
2. Instala las dependencias:
   ```bash
   flutter pub get
   ```
3. Verifica análisis estático y pruebas:
   ```bash
   flutter analyze
   flutter test
   ```
4. Ejecuta en un teléfono Android conectado por USB (recomendado porque en emulador no hay proximidad real ni flash LED):
   ```bash
   flutter run
   ```
   *(Para generar el instalable: `flutter build apk --release`).*

---

## Decisiones Técnicas

1. **Cambio de proyecto (VINYLPRO con ARCore → GuardianPocket):**
   - *Alternativas:* Seguir intentando estabilizar planos verticales de ARCore en paredes lisas y vidrios vs. cambiar a una app basada en sensores físicos disponibles en casi cualquier Android.
   - *Elección y justificación:* Se eligió GuardianPocket porque el tracking de ARCore fallaba seguido en pruebas reales y bloqueaba el avance. Con acelerómetro + proximidad obtuvimos una solución confiable en ambos celulares del equipo.
   - *Consecuencias:* Se rehízo el esquema de Supabase y la arquitectura de pantallas, pero se ganó estabilidad total para la demo y el APK.

2. **Acelerómetro físico con filtro EMA en vez de `userAccelerometerEventStream()`:**
   - *Alternativas:* Usar el stream virtual sin gravedad de Android vs. leer el acelerómetro crudo y restar la gravedad manualmente con EMA (`g = 0.8 * g + 0.2 * raw`).
   - *Elección y justificación:* Teléfonos económicos como el Tecno Spark 30C pueden no tener giroscopio físico, haciendo que el acelerómetro lineal virtual no entregue datos. El filtro EMA funciona en todos los dispositivos.
   - *Consecuencias:* Pequeño cálculo extra por lectura, pero consistencia asegurada en ambos teléfonos.

3. **Fallback automático si el sensor de proximidad no responde (2 segundos):**
   - *Alternativas:* Bloquear la app si no hay proximidad vs. cambiar automáticamente a modo solo acelerómetro con umbral más alto.
   - *Elección y justificación:* En algunos equipos el sensor de proximidad virtual tarda o falla; el fallback evita que la app quede inutilizable y avisa al usuario con un banner claro.
   - *Consecuencias:* En modo fallback aumenta ligeramente la posibilidad de falsas alarmas, por eso se eleva el umbral de disparo.

4. **Servicio Foreground nativo en Kotlin para vigilancia con pantalla apagada:**
   - *Alternativas:* Mantener la app solo con pantalla encendida y `WakelockPlus` vs. agregar un `ForegroundService` nativo con `PARTIAL_WAKE_LOCK` y `FullScreenIntent`.
   - *Elección y justificación:* En la práctica, nadie guarda el teléfono en el bolsillo con la pantalla encendida. El servicio nativo permite bloquear la pantalla, seguir leyendo sensores y encender el teléfono automáticamente sobre el bloqueo para ingresar el PIN si hay un tirón.
   - *Consecuencias:* Se añadieron permisos Android (`FOREGROUND_SERVICE`, `USE_FULL_SCREEN_INTENT`, `POST_NOTIFICATIONS`) y un puente `MethodChannel`/`EventChannel` en `MainActivity.kt`.

---

## Pruebas y Validación

Se ejecutaron validaciones automáticas (`flutter analyze` con **0 problemas** y `flutter test` con **18/18 pruebas aprobadas**) y pruebas manuales en dispositivos físicos (Xiaomi 17T y Tecno Spark 30C):

| # | Caso de prueba | Tipo | Entrada / Acción | Resultado esperado | Resultado observado | Correcciones aplicadas |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Armado en bolsillo y disparo de alarma con pantalla apagada | Normal | Activar guardia, tapar proximidad (bolsillo), apagar pantalla, sacar de golpe y no poner PIN en 3 s. | Se arma correctamente, despierta la pantalla al detectar el tirón, suena la sirena por canal de alarma, parpadea el flash y registra el incidente en Supabase. | Cumplió lo esperado en ambos teléfonos usando `alerta_sonido.mp3` y flash LED. | Inicialmente sin servicio nativo dejaba de detectar con la pantalla apagada; se agregó `PocketGuardForegroundService.kt`. |
| 2 | Cancelación de falsa alarma con PIN | Normal | Disparar pre-alarma sacando el teléfono y digitar el PIN `1234` dentro de los 3 s. | Detiene la cuenta regresiva sin sonar sirena, vuelve a estado desarmado y guarda el registro como `Falsa alarma` en Pantalla 2. | Se canceló a tiempo y apareció en el Historial sincronizado con Supabase. | Ninguna en el flujo; se afinó el tamaño del teclado PIN para evitar desbordes en pantallas pequeñas. |
| 3 | Cambio de sensibilidad, PIN y diagnóstico desde Pantalla 3 | Normal | Cambiar perfil a *Mochila*, actualizar PIN, probar sirena/flash y recargar la app. | Los cambios se guardan en Supabase y los botones de diagnóstico activan el hardware real. | Persistencia y pruebas de hardware funcionaron correctamente. | Se ajustaron las pruebas unitarias tras el merge para inyectar `FakeGuardianRepository` y evitar llamadas HTTP reales en `flutter test`. |
| 4 | Intento de armado fuera del bolsillo | Error | Presionar **Activar Guardia** dejando el teléfono descubierto sobre la mesa durante los 3 s. | Aborta el armado, vuelve a desarmado y muestra el aviso *"Coloca el teléfono dentro del bolsillo o mochila para activar"*. | Se abortó correctamente y mostró el mensaje en rojo sin colgarse. | Ninguna, funcionó según la máquina de estados. |
| 5 | Fallo de proximidad (fallback) o permiso/hardware de flash no disponible | Error | Simular sensor de proximidad sin respuesta por >2 s o negar/fallar acceso al flash LED al disparar alerta. | Activa banner *"Modo Solo Acelerómetro activo"* y, si el flash falla, guarda el error en diagnóstico mientras la sirena sigue sonando sin crashear. | La app activó el modo fallback y nunca se cerró al fallar `torch_light`. | Se añadió guarda `Platform.isAndroid` en servicios de sensores/actuadores para que tampoco fallen al correr pruebas en escritorio Windows. |

---

## Uso Responsable de Inteligencia Artificial

| Herramienta / Uso | Qué se consultó o generó | Qué se aceptó, modificó o descartó | Evidencia de validación |
| --- | --- | --- | --- |
| Asistente IA (codificación) | Prototipo inicial de medición con ARCore (VINYLPRO) y puente nativo OpenGL/ARCore. | **Descartado:** tras probarlo en el Xiaomi 17T, ARCore no detectaba bien superficies verticales lisas ni vidrios y la cámara quedaba en negro al volver de galería. Decidimos descartar ARCore y cambiar al proyecto GuardianPocket. | Pruebas reales en dispositivo físico y pivote documentado en la sección de Decisiones Técnicas. |
| Asistente IA (codificación) | Estructura del servicio nativo `PocketGuardForegroundService.kt` y manejo de `PARTIAL_WAKE_LOCK` + `FullScreenIntent` en Android. | **Modificado:** se adaptó el archivo de audio para cargar nuestro `alerta_sonido.mp3` personalizado, se ajustaron las rutas de `flutter_assets` y se afinó la sincronización de eventos con `PocketGuardController`. | Compilación de APK real y pruebas con pantalla bloqueada en Xiaomi 17T y Tecno Spark 30C (`f29182f`, `efb0147`, `fb5a9c8`). |
| Asistente IA (pruebas y depuración) | Revisión de fallos en `flutter test` luego de unir `feature/history-settings` y `feature/guard-sensors` en `main`. | **Modificado y validado:** se identificó que las pruebas de Pantalla 1 estaban haciendo llamadas reales a Supabase y canales nativos en Windows; se inyectó `FakeGuardianRepository` y validaciones `Platform.isAndroid`. | Ejecución limpia de `flutter analyze` (0 issues) y `flutter test` (18/18 tests passing en commit `cdd1663`). |
| Asistente IA (documentación) | Revisión de cumplimiento contra la rúbrica de entrega para completar el `README.md`. | **Modificado:** se redactó todo en base al estado real del repositorio, hashes reales de commits y pruebas ejecutadas por el equipo. | Verificación directa con `git log`, `git status` y el archivo de especificación del deber. |

---

## Reflexión, Limitaciones y Mejoras Futuras

### Limitaciones actuales
- **Gestores agresivos de batería en Android:** Capas como HyperOS (Xiaomi) y HiOS (Tecno) pueden suspender servicios en segundo plano si el usuario no acepta la exclusión de optimización de batería cuando la app la solicita.
- **Calibración en actividades intensas:** En modo *fallback* (sin proximidad), movimientos muy bruscos como correr o saltar pueden acercarse al umbral de disparo.
- **Dependencia de red para el historial:** Si el teléfono está sin internet al momento de un incidente, el evento se mantiene en pantalla pero requiere conexión para sincronizarse con Supabase.

### Mejoras futuras
- Agregar cola local offline (SQLite / SharedPreferences) para reintentar automáticamente el envío de incidentes a Supabase cuando vuelva la señal.
- Incorporar envío opcional de ubicación GPS por SMS/WhatsApp a un contacto de emergencia cuando la alarma pase a estado disparado.
- Permitir grabar o elegir sonidos de alarma personalizados desde la propia Pantalla 3 sin recompilar el APK.

### Aprendizajes clave del equipo
Este proyecto nos sirvió bastante para repasar cosas prácticas que van directo para la evaluación: separar el estado compartido con `InheritedNotifier` (`GuardianScope`), trabajar con ramas de Git y resolver merges reales entre compañeros, manejar asincronía con `StreamSubscription` y `Timer` sin dejar fugas de memoria (`dispose`), integrar APIs REST con `http` y escribir pruebas unitarias/widget usando repositorios falsos (`FakeGuardianRepository`).

---

## Entregables Finales

- **APK instalable:** en release
- **Video demostrativo (3–5 min):**

https://github.com/user-attachments/assets/4ff771a5-bc25-4751-bc60-ff957d18a418
