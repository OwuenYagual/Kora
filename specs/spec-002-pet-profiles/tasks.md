# SPEC-002 · Tareas de perfiles de mascotas

**Estado:** APPROVED

Las tareas están en orden de dependencia. Cada casilla corresponde a un commit e incluye su prueba específica o un recorrido de aceptación en dispositivo. Las estimaciones suponen el SDK y los dispositivos preparados. La base Flutter inspeccionada está en `feat/spec-001-app-foundation-theme` (`9cd242200d3b40c3b5801656099a9d22e6eede24`). Debe estar disponible en la rama de implementación antes de T01.

**Cierre de cada tarea.** Escribir primero las pruebas automatizadas aplicables y comprobar el fallo que motiva el cambio. Para aceptación manual, preparar el recorrido y su resultado esperado antes de ejecutarlo. Usar SQLite real en persistencia, mediante `NativeDatabase.memory()` o archivos temporales en disco. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Si se modifican tablas o providers, ejecutar además `dart run build_runner build --delete-conflicting-outputs`. Si cambia el catálogo, ejecutar `flutter gen-l10n`. Revisar `git status --short` y marcar la casilla solo tras superar el cierre. Incluirla en el commit de la tarea con el formato `<tipo>(<feature>): <resumen imperativo en inglés> [SPEC-002]`.

**Interfaz móvil.** Consultar la guía instalada en `.agents/skills/frontend-design/SKILL.md` al trabajar en las pantallas. Aplicar los tokens y componentes de SPEC-001 según el [plan aprobado](plan.md).

**Plataformas.** Además del cierre en host, solo se compila, ejecuta y valida en Android cuando corresponda. `[~]` significa **Diferida a Release v1.0**. T07 y T13 se retoman en la estabilización previa al release y no bloquean el cierre actual de la especificación.

## 1. Persistencia local

- [x] **T01 — Migrar el almacenamiento local al esquema v2** · 60 min · [RF-01] [RF-12] [RNF-01]

  **Depende de.** Base Flutter de SPEC-001 indicada en el plan.

  **Archivos.** Crear `lib/core/storage/pet_tables.drift`, `test/core/storage/schema_v2_test.dart`, `test/core/storage/migration_v1_to_v2_test.dart` y `test/core/storage/fixtures/schema_v1.sql`. Modificar `lib/core/storage/foundation_tables.drift`, `lib/core/storage/app_database.dart`, `lib/features/home/data/drift_home_repository.dart`, `test/core/storage/database_reopen_test.dart`, `test/features/home/home_repository_test.dart`, `test/features/home/home_screen_test.dart`, `test/app/accessibility_journey_test.dart` y `test/features/startup/storage_access_test.dart`. Regenerar `lib/core/storage/app_database.g.dart`. Retirar `test/core/storage/schema_v1_test.dart` al trasladar sus comprobaciones al esquema v2 y a la migración.

  **Pruebas primero.** Comprobar en memoria las tablas, restricciones y semillas de v2. Congelar el SQL real de v1 con sus semillas. En disco temporal, comprobar la migración y las reaperturas con preferencia ausente, conocida o desconocida, conservando su fecha y el bit de sondeo. Con una segunda conexión que retenga una lectura en modo `DELETE` y con `busy_timeout=0`, provocar el fallo al confirmar y verificar que la base sigue íntegra en v1. Cubrir marcador inválido, reejecución válida y rechazo de v3. Adaptar los casos que provocaban fallos de Inicio mediante el marcador para que prueben un fallo de consulta real o de apertura controlada.

  **Implementación.** Elevar `schemaVersion` a 2. Crear `pets` con las restricciones del plan y conservar la semilla de sondeo. En `onUpgrade`, validar v1, crear `pets`, retirar el marcador y fijar la versión en una transacción. Mantener hasta T08 el contrato de Inicio existente con una comprobación de existencia en `pets`: devolver vacío solo si no hay filas y conservar la respuesta de fallo para resultados que el contrato anterior no puede representar. Las pruebas de sondeo verifican que la comprobación de acceso deja intactos los perfiles.

  **Hecho cuando.** La instalación nueva y la migrada coinciden, la reversión conserva v1 y pasan las regresiones de arranque e Inicio. Ejecutar el cierre común con generación de código y registrar el commit atómico.

- [x] **T02 — Validar el borrador y los datos del perfil** · 35 min · [RF-02] [RF-03] [RF-05] [RF-10]

  **Depende de.** T01.

  **Archivos.** Crear `lib/features/pets/domain/pet_profile.dart`, `lib/features/pets/domain/pet_draft.dart` y `test/features/pets/pet_draft_test.dart`.

  **Pruebas primero.** Probar alta mínima, espacios exteriores, 80 y 81 grafemas, emoji compuesto, «Otra», vaciado de opcionales, fecha bisiesta, fecha imposible, fecha futura y cambio de día local. Comprobar la detección de cambios respecto del perfil inicial al conservar, reemplazar o quitar una foto.

  **Implementación.** Definir `PetProfile`, su resumen y `PetDraft`. Validar con un contador inyectado y una fecha civil local suministrada a la operación. Mantener el texto completo al devolver errores por campo y representar por separado los datos iniciales, editados y la intención de foto.

  **Hecho cuando.** La prueba de dominio cubre cada regla y los errores conservan la entrada. Ejecutar el cierre común y registrar el commit atómico.

- [x] **T03 — Consultar y guardar perfiles con Drift** · 65 min · [RF-01] [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-07] [RF-08] [RF-09] [RF-11] [RF-12] [RNF-01]

  **Depende de.** T01 y T02.

  **Archivos.** Crear `lib/features/pets/domain/pet_repository.dart`, `lib/features/pets/data/drift_pet_repository.dart` y `test/features/pets/drift_pet_repository_test.dart`.

  **Pruebas primero.** Con `NativeDatabase.memory()`, probar alta, edición, identidad estable, actualización de ambos flujos, escritura rechazada y actualización de un identificador ausente. Probar resultados de detalle ausente e ilegible, lista parcial, todas las filas ilegibles y error de consulta completa. Verificar orden español con «Nina», «Niña», mayúsculas y tildes compuestas y descompuestas, además de ordinales antes y después de renombrar. En disco temporal, comprobar que la foto confirmada sobrevive al borrado del original.

  **Implementación.** Implementar `watchList()`, `watchById(id)`, `create(draft)` y `update(id, draft)`. Aislar errores al mapear filas y proyectar solo miniaturas en la lista. Ordenar y agrupar por la comparación española del plan y desempatar por ID. Validar antes de escribir y confirmar campos, foto y miniatura juntos. La edición exige exactamente una fila actualizada.

  **Hecho cuando.** Los flujos reflejan las escrituras confirmadas y una escritura rechazada conserva la versión anterior completa. Ejecutar el cierre común y registrar el commit atómico.

## 2. Canal fotográfico y estado

- [x] **T04 — Definir y probar el canal fotográfico de Flutter** · 30 min · [RF-04] [RF-05] [RNF-01]

  **Depende de.** T02.

  **Archivos.** Crear `lib/features/pets/domain/pet_photo_source.dart`, `lib/features/pets/data/platform_pet_photo_source.dart` y `test/features/pets/platform_pet_photo_source_test.dart`.

  **Pruebas primero.** Simular respuestas del canal y comprobar métodos, bytes de foto y miniatura, cancelación y códigos `permissionDenied`, `unavailable` y `unreadable`.

  **Implementación.** Adaptar el canal `kora/pet_photo`, con métodos `capture` y `pick`, al contrato de dominio. Traducir errores de plataforma en resultados que el formulario pueda presentar.

  **Hecho cuando.** El contrato Dart distingue selección, cancelación y fallo. T06, T07, T12 y T13 verifican el comportamiento nativo. Ejecutar el cierre común y registrar el commit atómico.

- [x] **T05 — Gestionar el borrador y la escritura con Riverpod** · 45 min · [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-09] [RF-10] [RF-11] [RNF-02]

  **Depende de.** T03 y T04.

  **Archivos.** Modificar `lib/app/app_providers.dart`. Crear `lib/features/pets/presentation/pet_form_controller.dart` y `test/features/pets/pet_form_controller_test.dart`.

  **Pruebas primero.** Probar alta y edición con SQLite real y tiempos de escritura controlados. Cubrir validación, doble pulsación, cancelación o fallo de foto, reemplazo, retirada, error de escritura y reintento. Comprobar que una actualización del perfil observado conserva el borrador modificado.

  **Implementación.** Componer `petRepositoryProvider` con `DatabaseSession.open` e inyectar el conteo de grafemas de Flutter. Componer `petPhotoSourceProvider` con el adaptador nativo. Crear un controlador por ruta que conserve el borrador, bloquee operaciones duplicadas y publique el resultado después del commit.

  **Hecho cuando.** Cada envío tiene un solo resultado y el fallo conserva todos los valores y la foto pendiente. Ejecutar el cierre común con generación de código y registrar el commit atómico.

- [x] **T06 — Conectar cámara y selector nativos en Android** · 50 min · [RF-04] [RF-05] [RNF-01]

  **Depende de.** T04.

  **Archivos.** Modificar `android/app/src/main/kotlin/com/example/kora/MainActivity.kt` y `android/app/src/main/AndroidManifest.xml`. Crear `android/app/src/main/res/xml/pet_photo_paths.xml`. Reutilizar las pruebas de contrato en `test/features/pets/platform_pet_photo_source_test.dart`.

  **Pruebas primero.** Antes del código nativo, definir los casos manuales de selección, captura, cancelación, cámara no disponible, URI ilegible, orientación y limpieza de temporales. Usar los resultados esperados del contrato Dart como oráculo de la comprobación del canal. Ejecutar el recorrido visible en T12, cuando el formulario esté conectado.

  **Casos manuales para T12.**

  | Caso | Resultado esperado del canal y del dispositivo |
  |---|---|
  | Seleccionar una imagen local en modo avión y confirmar | `pick` devuelve `photoJpeg` y `thumbnailJpeg`; el original conserva su ubicación y contenido. |
  | Capturar y confirmar una imagen | `capture` devuelve ambos JPEG aunque la cámara no devuelva una URI en el resultado; el archivo temporal ya no existe al regresar. |
  | Volver desde el selector o la cámara sin confirmar | El método devuelve `null`, la foto anterior sigue disponible en el borrador y se elimina cualquier temporal de captura. |
  | Invocar captura en un dispositivo sin actividad de cámara | `capture` devuelve `unavailable` y no deja un temporal. |
  | Seleccionar una imagen corrupta o una URI cuyo proveedor no puede abrirla sin red | `pick` devuelve `unreadable`; una denegación explícita del permiso devuelve `permissionDenied`. El borrador conserva la foto anterior. |
  | Elegir imágenes con EXIF rotado o reflejado, una mayor de 1600 px y otra menor de 160 px | Ambos JPEG se ven derechos y conservan la proporción. Los lados mayores se limitan a 1600 y 160 px respectivamente; la imagen pequeña no se amplía. |
  | Forzar la pérdida del proceso durante una captura y volver a abrir la app | El siguiente arranque elimina la captura abandonada, no aplica ningún resultado anterior y permite volver a capturar. |

  **Implementación.** Usar `ACTION_OPEN_DOCUMENT` y `ACTION_IMAGE_CAPTURE` con `EXTRA_OUTPUT` y la URI privada de `FileProvider`. Limitar permisos y directorio, manejar resultado perdido y limpiar temporales al terminar y al reiniciar. Corregir orientación y generar fuera del hilo de interfaz los JPEG de hasta 1600 y 160 píxeles.

  **Hecho cuando.** Compila el destino Android y las pruebas de contrato quedan verdes. T12 registra la comprobación física de ambos métodos. Ejecutar el cierre común y registrar el commit atómico.

- [~] **T07 — Conectar cámara y selector nativos en iOS** · 50 min · [RF-04] [RF-05] [RNF-01] [RNF-04]

  **Depende de.** T04 y acceso a macOS con Xcode para comprobar la compilación.

  **Archivos.** Modificar `ios/Runner/AppDelegate.swift` e `ios/Runner/Info.plist`. Reutilizar las pruebas de contrato en `test/features/pets/platform_pet_photo_source_test.dart`.

  **Pruebas primero.** Antes del código nativo, definir los casos manuales de captura, selección, denegación, cancelación, cámara no disponible, imagen ilegible y orientación. Usar las respuestas de T04 como resultados esperados del canal. Validar los casos desde la interfaz en T13.

  **Implementación.** Registrar el canal en el motor implícito y presentar `PHPickerViewController` y la cámara de `UIImagePickerController` desde la escena activa. Declarar la descripción de cámara en español y devolver los dos JPEG normalizados asincrónicamente según el contrato.

  **Hecho cuando.** Compila el destino iOS y pasan las pruebas del contrato Dart. T13 registra la comprobación física, incluida la denegación. Ejecutar el cierre común y registrar el commit atómico.

## 3. Interfaz e integración

- [x] **T08 — Mostrar perfiles y fallos recuperables en Inicio** · 60 min · [RF-01] [RF-07] [RF-12] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T03 y T05.

  **Archivos.** Modificar `lib/app/app_providers.dart`, `lib/features/home/presentation/home_controller.dart`, `lib/features/home/presentation/home_screen.dart`, `test/features/home/home_screen_test.dart`, `test/app/accessibility_journey_test.dart`, `test/app/locale_and_lifecycle_test.dart`, `test/app/navigation_test.dart`, `test/features/appearance/settings_screen_test.dart`, `test/features/startup/startup_gate_test.dart` y `test/shared/accessibility_test.dart`. Retirar `lib/features/home/data/drift_home_repository.dart`, `lib/features/home/domain/home_repository.dart`, `lib/features/home/domain/pet_registry_status.dart` y `test/features/home/home_repository_test.dart` al trasladar su cobertura a T03. Ampliar `lib/l10n/app_es.arb` y regenerar `lib/l10n/app_localizations.dart` y `lib/l10n/app_localizations_es.dart`.

  **Pruebas primero.** Probar espera, vacío confirmado, datos, fallo parcial, todas las fichas ilegibles y fallo general. Verificar reintento sin suscripciones duplicadas ni emisiones anteriores, ordinal visible y anunciado, y Ajustes todavía accesible.

  **Implementación.** Conectar Inicio al flujo de `petRepositoryProvider`, mostrar los estados del plan y reemplazar las dependencias del marcador anterior. Incorporar nombre, especie, miniatura y ordinal en cada fila. Mantener el acceso existente a Ajustes hasta conectar las acciones de perfiles en T10. Adaptar en este commit las pruebas que sobrescriben el repositorio anterior.

  **Hecho cuando.** Una fila ilegible no oculta las legibles ni activa el estado vacío. Inicio y Ajustes conservan su comportamiento durante el cambio de fuente. Ejecutar el cierre común con generación de código y localizaciones y registrar el commit atómico.

- [x] **T09 — Construir la ficha y el formulario de perfiles** · 65 min · [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-08] [RF-09] [RF-10] [RF-11] [RF-12] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T05.

  **Archivos.** Crear `lib/features/pets/presentation/pet_detail_screen.dart`, `lib/features/pets/presentation/pet_form_screen.dart`, `test/features/pets/pet_detail_screen_test.dart` y `test/features/pets/pet_form_screen_test.dart`. Ampliar `lib/l10n/app_es.arb` y regenerar `lib/l10n/app_localizations.dart` y `lib/l10n/app_localizations_es.dart`.

  **Pruebas primero.** Montar ambas pantallas con sus dependencias de prueba. Cubrir detalle reactivo, datos desconocidos, error y reintento, validación, foto y vista previa, edición precargada, espera, error de escritura y borrador conservado. Comprobar volver durante el guardado y el diálogo de descarte con cambios de foto.

  **Implementación.** Crear `petDetailProvider(id)` y las pantallas con el controlador y el repositorio existentes. Usar `PopScope` para la protección de salida y `SectionLayout`, `StatusPanel`, `KoraTheme` y `DesignTokens` para disposición, estado, idioma y accesibilidad.

  **Hecho cuando.** Los widgets son comprobables en rutas de prueba, con textos en español, objetivos táctiles de 48 × 48 y contenido alcanzable con texto máximo. Ejecutar el cierre común con generación de código y localizaciones y registrar el commit atómico.

- [x] **T10 — Conectar las rutas de alta, ficha y edición** · 40 min · [RF-01] [RF-06] [RF-07] [RF-08] [RF-09] [RF-10] [RNF-03] [RNF-04]

  **Depende de.** T06, T08 y T09.

  **Archivos.** Modificar `lib/app/navigation_shell.dart`, `lib/features/home/presentation/home_screen.dart`, `test/app/navigation_test.dart`, `test/features/home/home_screen_test.dart`, `test/features/appearance/settings_screen_test.dart`, `test/app/accessibility_journey_test.dart` y `test/shared/accessibility_test.dart`. Añadir el CTA a `lib/l10n/app_es.arb` si aún no existe y regenerar `lib/l10n/app_localizations.dart` y `lib/l10n/app_localizations_es.dart` cuando se modifique.

  **Pruebas primero.** Escribir pruebas de navegación para alta desde el vacío y la lista, ficha por ID y edición desde la ficha. Comprobar ausencia de barra inferior en rutas de perfiles, acceso a Ajustes desde la barra de Inicio y destinos de retorno tras guardar o descartar.

  **Implementación.** Apilar `/pets/new`, `/pets/:id` y `/pets/:id/edit` mediante rutas Material con argumentos tipados. Enlazar «Registrar mascota» como única acción del bloque vacío y como acción disponible en la lista. Volver a Inicio tras un alta y a la ficha reactiva tras una edición.

  **Hecho cuando.** El recorrido real usa los destinos previstos y cada confirmación navega una sola vez. Ejecutar el cierre común y regenerar las localizaciones si se modifica el catálogo y registrar el commit atómico.

## 4. Aceptación

- [x] **T11 — Verificar el recorrido completo con SQLite real** · 40 min · [RF-01] [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-07] [RF-08] [RF-09] [RF-10] [RF-11] [RF-12] [RNF-01] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T10.

  **Archivos.** Ampliar `test/app/accessibility_journey_test.dart` y `test/app/locale_and_lifecycle_test.dart`. Por alcance, las pruebas usan las rutas ya integradas y solo simulan el canal fotográfico.

  **Pruebas primero.** Escribir un recorrido desde vacío hasta alta, consulta y edición con reapertura sobre el mismo archivo temporal. Incluir especie «Otra», errores de campo, dos homónimos, foto, descarte, guardado fallido y reintento, fallo de consulta y tema persistido. Ejercitar pantalla estrecha, dispositivo en inglés, claro y oscuro y texto máximo.

  **Verificación.** Ejecutar el flujo a través de `KoraApp` y comprobar la lista y la ficha antes y después de reabrir. Verificar persistencia, etiquetas en español, orden de foco, controles alcanzables y anuncios semánticos.

  **Hecho cuando.** El recorrido automatizado pasa sobre SQLite real. Las pruebas de widget comprueban semántica, y los lectores físicos se validan en T12 y T13. Ejecutar el cierre común y registrar el commit atómico.

- [x] **T12 — Validar el recorrido offline en Android con TalkBack** · 35 min · [RF-04] [RF-05] [RF-06] [RF-07] [RF-09] [RF-10] [RNF-01] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T11 y un teléfono Android con cámara y TalkBack.

  **Archivos.** Registrar la evidencia en esta tarea de `specs/spec-002-pet-profiles/tasks.md`. Usar la suite de T11 como comprobación automatizada previa.

  **Pruebas primero.** Ejecutar los casos nativos de T06 y el recorrido de aceptación con cámara, selector y fotos disponibles localmente. En modo avión, dar de alta, consultar, cambiar y quitar la foto, cancelar una selección y comprobar los mensajes de fallo aplicables. Borrar el original de prueba y reabrir. Verificar texto máximo, orden y anuncios con TalkBack.

  **Verificación.** Registrar revisión, dispositivo, versión del sistema y resultado de cada caso. Comprobar los estados de formulario y la última versión confirmada al interrumpir y reabrir.

  **Evidencia de aceptación.** Se compiló e instaló la revisión `5e899fc553e11ae6e60ad8601b8ba97d605d3361` en un ALT LX3 con Android 14 (API 34). La persona que realizó el recorrido manual confirmó los seis casos del checklist, sin incidencias reportadas. El formato y el análisis estático pasaron, al igual que las 150 pruebas de la suite de host.

  | Caso | Resultado manual confirmado |
  |---|---|
  | Inicio y alta | Conforme. Inicio vacío, alta y avisos de campos obligatorios, incluida la especie «Otra». |
  | Cámara y selector | Conforme. Captura y selección local en modo avión, vista previa, cancelación y mensajes de fallo aplicables. |
  | Guardado, orden y consulta | Conforme. Alta única, fichas independientes y lectura de los ordinales de las dos mascotas homónimas. |
  | Edición, descarte y retorno | Conforme. Cambio y retirada de foto, conservación del borrador al seguir editando y retorno al destino previsto tras guardar o descartar. |
  | Persistencia e interrupción | Conforme. Recuperación de los datos y la foto confirmados al reabrir, incluso después de borrar el original, e integridad tras interrumpir el recorrido. |
  | Foco, anuncios y texto | Conforme. Orden de foco y controles alcanzables con texto máximo, anuncios en español con Android en inglés y recorrido en Claro y Oscuro. |

  **Hecho cuando.** Quedan registrados los resultados del dispositivo y pasa la suite de cierre. Ejecutar el cierre común y registrar el commit atómico.

- [~] **T13 — Validar el recorrido offline en iOS con VoiceOver** · 35 min · [RF-04] [RF-05] [RF-06] [RF-07] [RF-09] [RF-10] [RNF-01] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T07, T11, macOS con Xcode y un iPhone con cámara y VoiceOver. Independiente de la evidencia de T12.

  **Archivos.** Registrar la evidencia en esta tarea de `specs/spec-002-pet-profiles/tasks.md`. Usar la suite de T11 como comprobación automatizada previa.

  **Pruebas primero.** Ejecutar los casos nativos de T07, incluidas denegación de cámara y cancelación del selector. En modo avión, recorrer alta, consulta y edición con foto local. Borrar el original de prueba, reabrir y comprobar persistencia. Verificar texto máximo, orden y anuncios con VoiceOver.

  **Verificación.** Registrar revisión, dispositivo, versión del sistema y resultado de cada caso. Comprobar los estados de formulario y la última versión confirmada al interrumpir y reabrir.

  **Hecho cuando.** Quedan registrados los resultados del dispositivo y pasa la suite de cierre. Ejecutar el cierre común y registrar el commit atómico.

## 5. Trazabilidad

Los identificadores de cada tarea permiten consultar sus requisitos y la tabla permite localizar todas las tareas de un requisito. T11 verifica su integración en el recorrido automatizado.

| RF / RNF | Tareas |
|---|---|
| RF-01 | T01, T03, T08, T10, T11 |
| RF-02 | T02, T03, T05, T09, T11 |
| RF-03 | T02, T03, T05, T09, T11 |
| RF-04 | T03, T04, T05, T06, T07 `[~]`, T09, T11, T12, T13 `[~]` |
| RF-05 | T02, T03, T04, T05, T06, T07 `[~]`, T09, T11, T12, T13 `[~]` |
| RF-06 | T03, T05, T09, T10, T11, T12, T13 `[~]` |
| RF-07 | T03, T08, T10, T11, T12, T13 `[~]` |
| RF-08 | T03, T09, T10, T11 |
| RF-09 | T03, T05, T09, T10, T11, T12, T13 `[~]` |
| RF-10 | T02, T05, T09, T10, T11, T12, T13 `[~]` |
| RF-11 | T03, T05, T09, T11 |
| RF-12 | T01, T03, T08, T09, T11 |
| RNF-01 | T01, T03, T04, T06, T07 `[~]`, T11, T12, T13 `[~]` |
| RNF-02 | T05, T08, T09, T11, T12, T13 `[~]` |
| RNF-03 | T08, T09, T10, T11, T12, T13 `[~]` |
| RNF-04 | T07 `[~]`, T08, T09, T10, T11, T12, T13 `[~]` |
