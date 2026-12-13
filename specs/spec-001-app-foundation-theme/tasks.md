# SPEC-001 · Tareas de inicio, navegación y apariencia

**Estado:** APPROVED

Las tareas están en orden de dependencia. Cada casilla corresponde a un commit e incluye su prueba específica. Las estimaciones suponen el SDK y un emulador o dispositivo Android preparados. Durante el desarrollo, compilar, ejecutar y realizar QA únicamente en Android.

**Cierre de cada tarea.** Incluir la casilla marcada en el mismo commit que el cambio. Usar el formato `<tipo>(<feature>): <resumen imperativo en inglés> [SPEC-001]`. Para cambios en Dart, verificar formato, `dart analyze --fatal-infos` y `flutter test --no-pub`. Cuando cambien tablas o providers, ejecutar también la generación indicada en `AGENTS.md`.

## 1. Base del proyecto

- [x] **T01 · Registrar las dependencias autorizadas** · 20 min · [RF-01] [RF-03] [RF-05] [RF-06]

  **Hecho cuando:** `spec.md` recoge la aprobación explícita de los paquetes adicionales enumerados en `plan.md`, antes de incorporarlos al manifiesto.

- [x] **T02 · Inicializar el proyecto Flutter para Android e iOS** · 30 min · [RF-01]

  **Hecho cuando:** existen ambos proyectos de plataforma, el manifiesto admite Dart 3.x, el análisis activa `strict-casts` y `strict-raw-types`, y pasa una prueba mínima de montaje.

- [x] **T03 · Configurar las dependencias de ejecución y desarrollo** · 20 min · [RF-01] [RF-05] [RF-06]

  **Hecho cuando:** Flutter resuelve las dependencias autorizadas para Riverpod, Drift, almacenamiento privado, localización, generación y pruebas; el archivo de bloqueo registra las versiones resueltas.

- [x] **T04 · Activar la localización en español** · 25 min · [RF-01] [RF-02] [RF-03] [RF-05] [RF-06] [RF-07] [RF-09] [RF-10] [RF-11]

  **Hecho cuando:** `gen-l10n` genera el catálogo desde `lib/l10n/app_es.arb` y una prueba con idioma del dispositivo en inglés obtiene en español los mensajes de arranque, navegación, apariencia y reintento del plan.

## 2. Persistencia local

- [x] **T05 · Crear el esquema Drift v1** · 30 min · [RF-01] [RF-02] [RF-05] [RF-09]

  **Hecho cuando:** una prueba con `NativeDatabase.memory()` comprueba que la inicialización transaccional crea las tres tablas, una fila con `probe_bit = 0`, una fila de registro `empty` y ninguna preferencia.

- [x] **T06 · Abrir y conservar la base privada de la sesión** · 25 min · [RF-01] [RF-06] [RF-07]

  **Hecho cuando:** `kora.sqlite` se abre en segundo plano en el directorio de soporte. En disco temporal, reabrir conserva los datos y un archivo inválido o de versión desconocida produce un fallo sin reemplazarse.

- [x] **T07 · Comprobar lectura y escritura confirmada** · 30 min · [RF-01] [RF-06] [RF-07]

  **Hecho cuando:** las pruebas distinguen acceso confirmado, fallo de lectura y fallo de escritura. Con SQLite en modo `query_only`, la lectura pasa, la escritura falla y la preferencia permanece intacta.

- [x] **T08 · Leer la preferencia de apariencia** · 20 min · [RF-04] [RF-09]

  **Hecho cuando:** el repositorio distingue ausencia, `system`, `light`, `dark` y valor ilegible. Leer dos veces el valor ilegible conserva tanto su contenido como su fecha.

- [x] **T09 · Guardar la elección y su fecha de forma atómica** · 25 min · [RF-05] [RF-09] [RF-10]

  **Hecho cuando:** una escritura confirmada guarda elección y fecha UTC en milisegundos; una fallida conserva ambas anteriores. Una prueba guarda `dark`, cierra la conexión y recupera `dark` al reabrir el archivo.

- [x] **T10 · Consultar el estado inicial del registro de mascotas** · 20 min · [RF-02] [RF-11]

  **Hecho cuando:** con SQLite real, la consulta devuelve vacío confirmado con la fila `empty`, fallo al retirarla y vacío confirmado tras restituirla y consultar de nuevo.

## 3. Controladores y recuperación

- [x] **T11 · Modelar el acceso inicial en Riverpod** · 25 min · [RF-01] [RF-06]

  **Hecho cuando:** las pruebas observan `Checking` y después el resultado correspondiente a lectura fallida, escritura fallida o acceso confirmado. Mientras la escritura espera confirmación, el estado sigue siendo `Checking`.

- [x] **T12 · Aplicar el plazo de diez segundos** · 20 min · [RF-06] [RF-07]

  **Hecho cuando:** con reloj controlado, el intento sigue pendiente a los 9999 ms y vence a los 10 000 ms. Si se confirma un fallo antes, se conserva su causa específica.

- [x] **T13 · Aislar reintentos y resultados tardíos** · 30 min · [RF-06] [RF-07]

  **Hecho cuando:** dos pulsaciones durante un reintento producen una sola apertura. Completar el intento anterior fuera de plazo no abre Inicio ni cierra la conexión vigente. La liberación del recurso anterior cuenta dentro del nuevo plazo.

- [x] **T14 · Resolver la apariencia al terminar el arranque** · 25 min · [RF-01] [RF-04] [RF-07] [RF-08] [RF-09]

  **Hecho cuando:** con acceso confirmado, las pruebas distinguen elección guardada, «Sistema» por primera apertura y «Sistema» con aviso por preferencia ilegible o todavía pendiente al vencer el plazo. Un fallo general confirmado mantiene bloqueada la entrada.

- [x] **T15 · Aplicar el cambio de tema tras confirmar el guardado** · 25 min · [RF-04] [RF-05]

  **Hecho cuando:** mientras el guardado está pendiente se observa el tema anterior y el estado de progreso. Al confirmar, se aplica la elección una vez; si es «Sistema», se usa la apariencia vigente en ese momento.

- [x] **T16 · Recuperar un guardado fallido** · 25 min · [RF-05] [RF-09] [RF-10]

  **Hecho cuando:** el fallo conserva el tema efectivo y la elección pendiente. «Reintentar» confirma una sola escritura. Elegir expresamente «Sistema» reemplaza una preferencia ilegible y retira el aviso únicamente tras el éxito.

## 4. Interfaz e integración

- [x] **T17 · Definir los temas Material 3 y empaquetar Roboto** · 30 min · [RF-03] [RF-04] [RF-08]

  **Hecho cuando:** las pruebas comprueban los pares de color y contraste, tamaños, pesos, interlíneas y espaciados del plan en ambos temas. Roboto y su licencia están incluidos como recursos locales.

- [x] **T18 · Construir la disposición de sección y el panel de estado** · 25 min · [RF-02] [RF-06] [RF-07] [RF-10] [RF-11]

  **Hecho cuando:** las pruebas distinguen espera, información y error; el error tiene icono y texto, cada cambio se anuncia una vez y la acción se puede alcanzar con texto ampliado.

- [x] **T19 · Conectar el arranque a la pantalla de acceso** · 30 min · [RF-01] [RF-06] [RF-07] [RF-08]

  **Hecho cuando:** con la apertura retenida, el primer fotograma muestra «Abriendo los datos del dispositivo». Cada fallo presenta su mensaje y «Reintentar», mantiene oculta la barra inferior y sigue el tema del dispositivo mientras se desconoce la preferencia.

- [x] **T20 · Construir la navegación Inicio–Ajustes** · 25 min · [RF-01] [RF-03]

  **Hecho cuando:** confirmar el acceso abre Inicio. Seleccionar un destino actualiza contenido, indicador visual y selección accesible; pulsar el destino activo conserva la pantalla y volver desde Ajustes lleva a Inicio.

- [x] **T21 · Conectar Inicio a la consulta local** · 30 min · [RF-02] [RF-03] [RF-11]

  **Hecho cuando:** solo una consulta que confirma `empty` muestra «Aún no tienes mascotas registradas» y «Abrir Ajustes». Ante un fallo, Ajustes sigue accesible y «Reintentar» repite únicamente la consulta de Inicio.

- [x] **T22 · Conectar el selector de apariencia en Ajustes** · 30 min · [RF-04] [RF-05] [RF-09] [RF-10]

  **Hecho cuando:** las tres opciones exponen su selección visual y accesible. Una prueba de widget recorre guardado pendiente, fallo, reintento y éxito; otra confirma «Sistema» después de entrar con una preferencia ilegible.

- [x] **T23 · Conservar sección y tema al reanudar Kora** · 20 min · [RF-03] [RF-04] [RF-08]

  **Hecho cuando:** al volver desde segundo plano, el primer fotograma conserva Ajustes y muestra el tema vigente con «Sistema». Al repetir con «Claro» u «Oscuro», mantiene la elección explícita.

## 5. Aceptación

- [x] **T24 · Verificar idioma y accesibilidad del recorrido completo** · 30 min · [RF-02] [RF-03] [RF-05] [RF-06] [RF-07] [RF-09] [RF-10] [RF-11]

  **Hecho cuando:** en pantalla estrecha, con texto ampliado y dispositivo en otro idioma, se leen íntegros los mensajes en español, se alcanzan los controles y se reconoce la selección en ambos temas. Los objetivos táctiles miden al menos 48 × 48 unidades lógicas.

- [x] **T25 · Validar primer uso y reapertura en Android** · 25 min · [RF-01] [RF-02] [RF-03] [RF-04] [RF-05] [RF-08]

  **Hecho cuando:** queda registrado el dispositivo y el resultado de una primera apertura en modo avión, navegación a Ajustes, cambio de tema, cierre, reapertura y regreso desde segundo plano. El recorrido es operable con TalkBack y texto al máximo.

  **Resultado en Android (2026-12-09).** Teléfono físico HONOR ALT-LX3 con Android 14 y APK de depuración de `4013669`. Con los datos de Kora vaciados, modo avión activo y sin red predeterminada, la app abrió Inicio en oscuro con el mensaje de registro vacío. Con TalkBack activo y el tamaño del texto en «Enorme» (`font_scale=1.45`), se verificaron los anuncios y se usaron los gestos del lector para abrir Ajustes y elegir «Claro». Al volver del segundo plano, Ajustes permaneció abierto con «Claro» seleccionado. Tras detener el proceso y abrir de nuevo en modo avión, Inicio conservó el tema claro. Se restauraron los ajustes del teléfono y se verificó la integridad de la base original mediante SHA-256.

- [~] **T26 · Validar primer uso y reapertura en iOS** · **Diferida a Release v1.0** · 25 min · [RF-01] [RF-02] [RF-03] [RF-04] [RF-05] [RF-08]

  **Hecho cuando:** queda registrado el dispositivo y el resultado del mismo recorrido en modo avión, incluida la persistencia de la elección tras reapertura y el uso de Inicio y Ajustes con VoiceOver y texto al máximo.

- [x] **T27 · Cerrar la trazabilidad de SPEC-001** · 20 min · [RF-01] a [RF-11]

  **Hecho cuando:** cada RF tiene una prueba identificada que pasa, constan los resultados de Android (T25), repetir la generación deja los archivos sin diferencias y pasan formato, análisis y `flutter test --no-pub`.

  **Verificación de cierre.** `dart run build_runner build` y `flutter gen-l10n` dejaron los artefactos sin diferencias de contenido en Git. El formato no requirió cambios, `dart analyze --fatal-infos` no reportó incidencias y `flutter test --no-pub` pasó las 95 pruebas.

### Trazabilidad de la validación por plataforma

| Tarea | Requisitos | Estado | Hito |
|---|---|---|---|
| T25 · Android | RF-01 a RF-05 y RF-08 | `[x]` Completada | Cierre de SPEC-001 |
| T26 · iOS | RF-01 a RF-05 y RF-08 | `[~]` Diferida a Release v1.0 | Estabilización previa a v1.0 |

### T27 · Matriz de trazabilidad

La columna Android se refiere al [resultado de T25](#5-aceptación), registrado el 9 de diciembre de 2026 en un HONOR ALT-LX3 con Android 14. T26 (iOS) queda diferida a la estabilización previa a Release v1.0.

| Requisito | Pruebas automatizadas en host | Evidencia Android (T25) |
|---|---|---|
| RF-01 | [Navegación](../../test/app/navigation_test.dart#L42) abre Inicio tras confirmar acceso. [Almacenamiento](../../test/features/startup/storage_access_test.dart#L26) verifica el commit de la comprobación. | Primera apertura con datos vaciados, modo avión y sin red predeterminada. Kora abrió Inicio directamente. |
| RF-02 | [Inicio](../../test/features/home/home_screen_test.dart#L57) muestra el vacío confirmado y permite abrir Ajustes. | Inicio mostró el registro vacío. Se abrió Ajustes con TalkBack. |
| RF-03 | [Navegación](../../test/app/navigation_test.dart#L42) comprueba ambos destinos y [el cambio de sección](../../test/app/navigation_test.dart#L80) verifica los indicadores visual y semántico. | Navegación a Ajustes con TalkBack y texto en «Enorme». |
| RF-04 | [Ciclo de vida](../../test/app/locale_and_lifecycle_test.dart#L82) comprueba «Sistema» por defecto y el primer fotograma al reanudar con cada opción. [Apariencia](../../test/features/appearance/appearance_controller_test.dart#L60) verifica los cambios de brillo con «Sistema». | Primera apertura en oscuro. Después de elegir «Claro», el regreso desde segundo plano conservó Ajustes y la selección. |
| RF-05 | [Ajustes](../../test/features/appearance/settings_screen_test.dart#L54) verifica el estado pendiente y la aplicación de «Oscuro» tras guardar. [Reapertura](../../test/core/storage/database_reopen_test.dart#L39) comprueba que se recupera la elección del mismo archivo SQLite. | Se eligió «Claro» con TalkBack y, tras detener el proceso y reabrir en modo avión, Inicio conservó el tema claro. |
| RF-06 | [Pantalla de acceso](../../test/features/startup/startup_gate_test.dart#L26) verifica la espera y [los tres avisos](../../test/features/startup/startup_gate_test.dart#L63), incluido el vencimiento a los 10 segundos, con la navegación bloqueada. | El recorrido de T25 comprobó el acceso exitoso. |
| RF-07 | [Pantalla de acceso](../../test/features/startup/startup_gate_test.dart#L100) comprueba un solo intento y vuelve a ofrecer «Reintentar» si falla. [Controlador](../../test/features/startup/startup_controller_test.dart#L148) descarta el resultado vencido y recupera la elección guardada. [SQLite](../../test/features/startup/storage_access_test.dart#L39) confirma que el reintento conserva los datos. | Sin escenario de reintento registrado en T25. |
| RF-08 | [Pantalla de acceso](../../test/features/startup/startup_gate_test.dart#L26) y [ciclo de vida](../../test/app/locale_and_lifecycle_test.dart#L161) verifican la apariencia del dispositivo durante la espera y los avisos de arranque. | Primera apertura en oscuro como observación del recorrido. Los cambios durante la espera y los avisos se verifican en host. |
| RF-09 | [Ajustes](../../test/features/appearance/settings_screen_test.dart#L136) comprueba la entrada con «Sistema», el aviso y la conservación del valor hasta confirmar una nueva elección. | Sin escenario de preferencia ilegible registrado en T25. |
| RF-10 | [Ajustes](../../test/features/appearance/settings_screen_test.dart#L54) verifica que el fallo conserva «Claro», ofrece «Reintentar» y aplica «Oscuro» tras la confirmación. | Sin fallo de guardado registrado en T25. |
| RF-11 | [Inicio](../../test/features/home/home_screen_test.dart#L98) comprueba que el fallo mantiene Ajustes accesible y que el reintento muestra el vacío solo tras confirmarlo. | El recorrido de T25 comprobó la consulta exitosa con registro vacío. |
