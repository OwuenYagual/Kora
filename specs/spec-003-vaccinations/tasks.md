# SPEC-003 · Tareas de registro e historial de vacunas

**Estado:** APPROVED

Las tareas están en orden de dependencia. Cada casilla corresponde a un commit e incluye una prueba específica o un recorrido de aceptación. Las estimaciones suponen el SDK y los dispositivos preparados. La base es la [especificación aprobada](spec.md) en `043cdbf` y el [plan aprobado](plan.md) en `3af1687` sobre `feat/spec-003-vaccinations`.

**Cierre de cada tarea.** Escribir primero la prueba y comprobar el fallo que motiva el cambio. Para aceptación manual o documental, preparar antes el recorrido o la lista de control y sus resultados esperados. Usar SQLite real mediante `NativeDatabase.memory()` o archivos temporales en disco. Prohibido simular Drift o sus consultas. Si cambian tablas, providers o modelos Freezed, ejecutar `dart run build_runner build --delete-conflicting-outputs`. Si cambia el catálogo, ejecutar `flutter gen-l10n`. Comprobar el resultado específico y las verificaciones de host de cada casilla, sin diferencias de formato, errores, advertencias ni pruebas fallidas. Revisar `git status --short` y `git diff --stat`. Marcar la casilla con `[x]` solo tras el cierre y añadir este archivo al commit atómico de la tarea. Formato obligatorio `<tipo>(<feature>): <resumen imperativo en inglés> [SPEC-003]`. No incluir bases de prueba, secretos ni artefactos locales.

**Interfaz móvil.** Consultar `.agents/skills/frontend-design/SKILL.md` al implementar las pantallas. Aplicar Material 3, KoraTheme, DesignTokens, controles de al menos 48 × 48 dp y textos de interfaz y accesibilidad en español desde ARB. Mantener la lógica en dominio y acceder a los datos desde los repositorios. No añadir paquetes, permisos, avisos, sincronización ni cambios nativos.

**Plataformas.** Durante el desarrollo, las verificaciones automatizadas se ejecutan en host y la compilación, ejecución y aceptación móvil únicamente en Android. Mantener el código compartido compatible con iOS. `[~]` significa **Diferida a Release v1.0**. T19 se retoma en la estabilización previa a esa versión y no bloquea T20.

## 1. Localización y persistencia local

- [x] **T01 — Preparar el catálogo español de vacunas** · 25 min · [RNF-03] [RNF-04]

  **Depende de.** Base de SPEC-002 y plan de SPEC-003 aprobados.

  **Archivos.** Ampliar `test/app/locale_and_lifecycle_test.dart` y `lib/l10n/app_es.arb`. Regenerar `lib/l10n/app_localizations.dart` y `lib/l10n/app_localizations_es.dart`.

  **Pruebas primero.** Comprobar con el dispositivo en inglés los mensajes en español, singular y plural de entradas ilegibles, campos obligatorios, nombres con ordinales y fechas prevista y real con año completo.

  **Implementación.** Añadir el catálogo vaccination del plan con parámetros ICU tipados y reutilizar las claves comunes. Incluir acciones, descartes, fallos y anuncios accesibles.

  **Hecho cuando:** El catálogo generado cubre todos los mensajes sin editar los generados a mano. Ejecutar `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): localize vaccination messages in Spanish [SPEC-003]`.

- [x] **T02 — Migrar las bases v1 y v2 al esquema v3** · 75 min · [RF-07] [RF-16] [RNF-01] [RNF-05]

  **Depende de.** T01.

  **Archivos.** Crear `lib/core/storage/vaccination_tables.drift`, `test/core/storage/fixtures/schema_v2.sql` y `test/core/storage/migration_v2_to_v3_test.dart`. Modificar `lib/core/storage/app_database.dart` y `test/core/storage/database_reopen_test.dart`. Regenerar lib/core/storage/app_database.g.dart. Renombrar y adaptar `test/core/storage/schema_v2_test.dart` a `test/core/storage/schema_v3_test.dart` y `test/core/storage/migration_v1_to_v2_test.dart` a `test/core/storage/migration_v1_to_v3_test.dart`. Reutilizar `test/core/storage/fixtures/schema_v1.sql`. Importar `lib/core/storage/pet_tables.drift` desde la nueva definición y reutilizar `lib/core/storage/database_connection.dart` sin modificar ambos archivos.

  **Pruebas primero.** Antes del cambio, congelar el DDL SQLite real de v2 y contrastar instalación nueva y actualizada desde v1. En memoria exigir semilla única, índice, claves foráneas activas y rechazo de autorreferencias, extremos repetidos y cruces entre mascotas. En disco probar v1 y v2, preferencia ausente, válida o desconocida, marca temporal, sondeo, perfiles homónimos, nulos, fotos, miniaturas, fichas ilegibles y secuencia tras un hueco. Probar esquema inválido, versión futura 4 y fallo de commit con segundo lector, journal DELETE y busy_timeout=0.

  **Implementación.** Elevar schemaVersion a 3. Activar y comprobar foreign_keys por conexión en beforeOpen. En onCreate usar createAll y la semilla existente. En onUpgrade aceptar solo 1→3 y 2→3. En una transacción validar v1 si procede, crear pets y retirar su marcador solo desde v1, validar la base v2 y añadir vaccinations, vaccination_completions e idx_vaccinations_pet_history según el plan. Comprobar foreign_key_check y fijar user_version al final, también en creación. Propagar errores sin recrear el archivo.

  **Hecho cuando:** Ambas rutas equivalen a una instalación nueva en estructura. Al reabrir, los datos previos siguen intactos byte por byte. Un fallo conserva la versión de origen sin objetos nuevos y permite reintentar tras liberar el bloqueo. Ejecutar `dart run build_runner build --delete-conflicting-outputs`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `db(vaccinations): migrate local vaccination storage to schema v3 [SPEC-003]`.

## 2. Dominio, repositorio y estado

- [x] **T03 — Validar el borrador y las fechas civiles** · 40 min · [RF-03] [RF-04] [RF-05] [RF-14] [RNF-01]

  **Depende de.** T02.

  **Archivos.** Crear `lib/features/vaccinations/domain/vaccination.dart`, `lib/features/vaccinations/domain/vaccination_draft.dart` y `test/features/vaccinations/vaccination_draft_test.dart`.

  **Pruebas primero.** Probar espacios, 0/1/80/81 grafemas en nombre, 500/501 en notas, emoji compuesto, opcionales vacíos y conservación del texto. Cubrir nacimiento conocido o ausente, ambos límites inclusivos, futuro, bisiesto, fecha imposible, fin de mes y año, cambio de día y zona horaria. Revalidar la próxima fecha al cambiar la aplicada.

  **Implementación.** Definir Vaccination, VaccinationCompletion y VaccinationDraft inmutables. Recortar extremos, normalizar opcionales vacíos a nulo e inyectar reloj local y contador de grafemas. Comprobar calendario por componentes y próxima fecha estrictamente posterior, incluso si ya pasó. Separar lectura histórica de validación de escritura.

  **Hecho cuando:** Los errores identifican cada campo sin truncar el borrador. Los días registrados no se desplazan con la zona ni se invalidan al cambiar el nacimiento. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): validate vaccination drafts and civil dates [SPEC-003]`.

- [x] **T04 — Resolver coincidencias, previsiones y continuidad** · 45 min · [RF-07] [RF-09] [RF-10] [RF-15] [RF-16] [RF-17] [RF-18] [RNF-05]

  **Depende de.** T03.

  **Archivos.** Crear `lib/features/vaccinations/domain/vaccination_rules.dart` y `test/features/vaccinations/vaccination_rules_test.dart`. Ampliar `lib/features/vaccinations/domain/vaccination.dart`.

  **Pruebas primero.** Probar coincidencias por mascota, nombre y día ignorando solo caja y espacios exteriores. Excluir el propio ID. Cubrir desempates, ordinales y fechas pasadas. Probar varias candidatas, cumplimiento anticipado, puntual o tardío, omisión y cadena A → B → C. Variar nombre, orden de fechas, notas y previsión de B para verificar cada vínculo por separado.

  **Implementación.** Construir VaccinationSnapshot y reglas puras. Ordenar historial por aplicación e ID descendentes y previsiones sin completar por fecha ascendente con desempate del historial. Agrupar ordinales visibles solo en coincidencias. Ofrecer previsiones de aplicaciones anteriores de igual nombre. Calcular vínculos que requieren confirmación para retirarlos.

  **Hecho cuando:** Las proyecciones mantienen el orden al editar y nunca completan por nombre o tiempo. Retirar B recupera la previsión de A y conserva C sin unirlas. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): derive vaccination history and completion rules [SPEC-003]`.

- [x] **T05 — Observar el historial y aislar filas ilegibles** · 45 min · [RF-02] [RF-07] [RF-08] [RF-12] [RF-17] [RNF-05]

  **Depende de.** T02 y T04.

  **Archivos.** Crear `lib/features/vaccinations/domain/vaccination_repository.dart`, `lib/features/vaccinations/data/drift_vaccination_repository.dart` y `test/features/vaccinations/drift_vaccination_repository_test.dart`.

  **Pruebas primero.** Con SQLite en memoria sembrar dos mascotas, vacío real, filas válidas, fecha imposible que pase el patrón SQL, relación incoherente y todas las filas ilegibles. Provocar un error de consulta real. Verificar emisiones tras cambios en ambas tablas y que leer no modifica datos.

  **Implementación.** Introducir el contrato de lectura de VaccinationRepository e implementarlo en DriftVaccinationRepository. Ampliar el contrato en T06–T08 con cada operación probada. En watchHistory filtrar por mascota, observar las dos tablas con readsFrom y unir ambos extremos por mascota e ID. Decodificar QueryRow.data por fila y verificar vínculos en segunda pasada.

  **Hecho cuando:** Se diferencian vacío, parcial, ninguna fila legible y fallo total. Los extremos inciertos se preservan y no generan previsiones falsas. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): observe vaccination history and isolate unreadable records [SPEC-003]`.

- [x] **T06 — Guardar aplicaciones y cumplimientos juntos** · 55 min · [RF-04] [RF-05] [RF-06] [RF-12] [RF-13] [RF-15] [RF-16] [RNF-01] [RNF-05]

  **Depende de.** T05.

  **Archivos.** Ampliar `lib/features/vaccinations/domain/vaccination_repository.dart`, `lib/features/vaccinations/data/drift_vaccination_repository.dart` y `test/features/vaccinations/drift_vaccination_repository_test.dart`. Crear `test/features/vaccinations/vaccination_reopen_test.dart`.

  **Pruebas primero.** En memoria comprobar nacimiento vigente, coincidencia antes de elegir previsión, omisión, selección única, decisiones vencidas y datos parciales. Forzar con un trigger de prueba el aborto al insertar la relación. En disco cerrar y reabrir con observaciones y ambas fechas.

  **Implementación.** Definir VaccinationWriteResult y VaccinationDecisions. Implementar create con transacciones cortas que relean la mascota y el historial. Devolver preguntas sin escribir, revalidar cada respuesta y guardar alta y vínculo juntos. Permitir altas con información parcial, limitar coincidencias a datos legibles y bloquear ante fallo total o mascota ausente.

  **Hecho cuando:** Solo una confirmación vigente completa la previsión. Un aborto deja intactas ambas tablas y el reintento persiste una sola aplicación. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): save vaccinations and confirmed completions atomically [SPEC-003]`.

- [x] **T07 — Editar aplicaciones sin perder relaciones válidas** · 45 min · [RF-03] [RF-04] [RF-05] [RF-09] [RF-12] [RF-13] [RF-14] [RF-15] [RF-16] [RNF-05]

  **Depende de.** T06.

  **Archivos.** Ampliar `lib/features/vaccinations/domain/vaccination_repository.dart`, `lib/features/vaccinations/data/drift_vaccination_repository.dart` y `test/features/vaccinations/drift_vaccination_repository_test.dart`.

  **Pruebas primero.** Con SQLite en memoria probar modificación de ambas fechas, retirada de notas, duplicado de otra entrada, original ausente o cambiado y escritura rechazada. Verificar vínculos entrante y saliente de B, incluyendo cambios compatibles, ruptura doble, cancelación y rechazo de respuestas obsoletas.

  **Implementación.** Implementar update por mascota e ID. Releer original y validar en cada intento. Pedir confirmación de todos los efectos antes de desvincular. Conservar la fecha real derivada de la aplicación actualizada y reactivar solo previsiones que sigan indicadas. Exigir una fila modificada y revertir ante fallo.

  **Hecho cuando:** Editar nunca crea otra aplicación ni confirma una previsión por sí solo. La ficha y el historial reflejan únicamente cambios confirmados. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): update vaccinations and preserve compatible dose links [SPEC-003]`.

- [x] **T08 — Eliminar una aplicación y recuperar sus previsiones** · 40 min · [RF-10] [RF-12] [RF-13] [RF-16] [RF-17] [RNF-01] [RNF-05]

  **Depende de.** T07.

  **Archivos.** Ampliar `lib/features/vaccinations/domain/vaccination_repository.dart`, `lib/features/vaccinations/data/drift_vaccination_repository.dart`, `test/features/vaccinations/drift_vaccination_repository_test.dart` y `test/features/vaccinations/vaccination_reopen_test.dart`.

  **Pruebas primero.** En memoria eliminar sucesivamente en escenarios independientes el origen, el cumplimiento, el eslabón intermedio y la última entrada. Cubrir una fila legible entre ilegibles, ID de otra mascota y una eliminación abortada por trigger tras retirar relaciones. Verificar reapertura en disco.

  **Implementación.** Implementar delete con cálculo previo de efectos y confirmación vigente. Retirar en una transacción los vínculos entrantes y salientes que tocan el ID antes de borrar la fila. Verificar recuentos, preservar las otras aplicaciones y traducir el error tras la reversión.

  **Hecho cuando:** La previsión original reaparece una sola vez si corresponde. Un fallo recupera todos los vínculos y el registro original. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): delete vaccinations and restore outstanding doses [SPEC-003]`.

- [x] **T09 — Compartir consultas reactivas por mascota** · 35 min · [RF-02] [RF-07] [RF-08] [RF-12] [RF-17] [RF-18] [RNF-02] [RNF-05]

  **Depende de.** T08.

  **Archivos.** Modificar `lib/app/app_providers.dart`. Crear `lib/features/vaccinations/presentation/vaccination_providers.dart` y `test/features/vaccinations/vaccination_providers_test.dart`. Reutilizar `lib/features/home/presentation/home_controller.dart` sin modificarlo.

  **Pruebas primero.** Usar ProviderContainer aislado y SQLite en memoria. Probar suscripción compartida, dos mascotas homónimas, detalle ausente, cambios de ordinal, actualización de ambas vistas, error total tras datos, reintento y descarte de emisiones de rutas cerradas.

  **Implementación.** Inyectar vaccinationRepositoryProvider desde databaseSessionProvider.open con reloj y grafemas. Crear vaccinationHistoryProvider como StreamProvider.autoDispose.family sin reintento automático. Derivar vaccinationDetailProvider y upcomingDosesProvider del mismo resultado y vaccinationIdentityProvider de homeControllerProvider.

  **Hecho cuando:** Inicio no abre historiales por fila. Un reintento invalida solo la consulta afectada y un fallo total no habilita acciones sobre datos anteriores. Ejecutar `dart run build_runner build --delete-conflicting-outputs`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): share reactive vaccination queries by pet [SPEC-003]`.

- [x] **T10 — Controlar el formulario y las decisiones de guardado** · 40 min · [RF-03] [RF-04] [RF-05] [RF-06] [RF-09] [RF-11] [RF-13] [RF-14] [RF-15] [RF-16] [RNF-02]

  **Depende de.** T09.

  **Archivos.** Crear `lib/features/vaccinations/presentation/vaccination_form_controller.dart` y `test/features/vaccinations/vaccination_form_controller_test.dart`.

  **Pruebas primero.** Probar con ProviderContainer alta y edición independientes, errores, doble envío, posibilidad de revisar, guardar de todas formas, omitir o elegir previsión, cancelar la desvinculación, editar tras responder, conflicto, fallo y reintento. Controlar la espera y cerrar la ruta antes del resultado.

  **Implementación.** Definir vaccinationFormControllerProvider como familia autoDispose de Notifier por instancia de ruta. Mantener original, borrador, cambios, respuestas, pregunta y progreso. Invalidar decisiones al editar y emitir cada transición una sola vez.

  **Hecho cuando:** Una escritura bloquea envíos y salida hasta obtener resultado. Los errores conservan valores y solo el éxito permite navegar. Ejecutar `dart run build_runner build --delete-conflicting-outputs`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): coordinate vaccination form decisions and writes [SPEC-003]`.

- [x] **T11 — Controlar la confirmación de eliminación** · 25 min · [RF-10] [RF-11] [RF-13] [RF-16] [RNF-02]

  **Depende de.** T09.

  **Archivos.** Crear `lib/features/vaccinations/presentation/vaccination_delete_controller.dart` y `test/features/vaccinations/vaccination_delete_controller_test.dart`.

  **Pruebas primero.** Probar pregunta inicial, cancelación, efectos que cambian antes de confirmar, doble pulsación, interrupción, fallo y reintento con nueva confirmación.

  **Implementación.** Crear vaccinationDeleteControllerProvider por detalle con descarte automático. Separar confirmación, progreso, fallo y éxito propio de una desaparición externa.

  **Hecho cuando:** El controlador solicita confirmación vigente, bloquea la salida durante la escritura y solo publica un éxito por operación. Ejecutar `dart run build_runner build --delete-conflicting-outputs`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): coordinate confirmed vaccination deletion [SPEC-003]`.

## 3. Interfaz e integración

- [x] **T12 — Presentar el historial y la identidad accesible** · 40 min · [RF-02] [RF-07] [RF-12] [RF-18] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T01 y T09.

  **Archivos.** Crear `lib/features/vaccinations/presentation/vaccination_history_screen.dart`, `lib/features/vaccinations/presentation/vaccination_identity.dart` y `test/features/vaccinations/vaccination_history_screen_test.dart`.

  **Pruebas primero.** Montar el historial con callbacks de prueba. Cubrir espera, vacío confirmado, empates, «Completada», lectura parcial, bloqueo total y reintento. Verificar ordinales visibles y semánticos de mascotas y vacunas, texto máximo y controles de 48 × 48 dp.

  **Implementación.** Construir VaccinationHistoryScreen con SafeArea, ListView.builder, identidad y StatusPanel. Exponer «Registrar vacuna» en vacío y con datos. Distinguir el aviso de coincidencias limitadas y permitir actuar sobre filas legibles. Compartir VaccinationIdentity en el recorrido.

  **Hecho cuando:** El historial distingue los estados sin falsos vacíos y anuncia una sola vez la identidad y las fechas de cada entrada. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): display accessible vaccination histories [SPEC-003]`.

- [x] **T13 — Construir el formulario y sus preguntas** · 55 min · [RF-03] [RF-04] [RF-05] [RF-06] [RF-09] [RF-11] [RF-13] [RF-14] [RF-15] [RF-16] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T10 y T12.

  **Archivos.** Crear `lib/features/vaccinations/presentation/vaccination_form_screen.dart`, `lib/features/vaccinations/presentation/vaccination_dialogs.dart` y `test/features/vaccinations/vaccination_form_screen_test.dart`.

  **Pruebas primero.** Montar alta y edición precargada. Probar campos obligatorios, fechas manuales, corrección sin truncar, quitar opcionales, revisar duplicado, elegir entre varias previsiones, omitir, desvincular, cancelar y volver. Comprobar gesto y botón con cambios y durante guardado, error y reintento.

  **Implementación.** Componer SectionLayout, Form, identidad y PopScope. Escuchar una sola vez cada pregunta. Restaurar foco, mantener el borrador y distinguir «Seguir editando» de «Descartar cambios». Mostrar «Guardando…» y cerrar solo al confirmar.

  **Hecho cuando:** El formulario conserva sus datos ante cancelaciones y fallos, comunica los errores por campo y produce un solo retorno al guardar. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): build vaccination forms and confirmation dialogs [SPEC-003]`.

- [x] **T14 — Mostrar el detalle y confirmar la eliminación** · 40 min · [RF-08] [RF-09] [RF-10] [RF-11] [RF-12] [RF-13] [RF-16] [RF-18] [RNF-02] [RNF-03] [RNF-04]

  **Depende de.** T11 y T13.

  **Archivos.** Crear `lib/features/vaccinations/presentation/vaccination_detail_screen.dart` y `test/features/vaccinations/vaccination_detail_screen_test.dart`. Ampliar `lib/features/vaccinations/presentation/vaccination_dialogs.dart`.

  **Pruebas primero.** Probar fecha desconocida, previsión completada y fecha real, datos actualizados al editar, registro ausente, error, reintento y confirmación con ordinales. Cubrir cancelar, volver, doble pulsación, fallo y nueva confirmación.

  **Implementación.** Mostrar VaccinationDetailScreen con SectionLayout, estado reactivo y acciones «Editar» y «Eliminar vacuna». Explicar cada efecto sobre otras dosis. Impedir salir durante «Eliminando…» y distinguir éxito propio de ausencia inesperada.

  **Hecho cuando:** Cancelar conserva el detalle. Solo la eliminación confirmada regresa una vez al origen y los fallos permiten reintentar. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): show vaccination details and deletion effects [SPEC-003]`.

- [x] **T15 — Presentar próximas dosis sin completar** · 30 min · [RF-08] [RF-12] [RF-16] [RF-17] [RF-18] [RNF-03] [RNF-04]

  **Depende de.** T12 y T14.

  **Archivos.** Crear `lib/features/vaccinations/presentation/upcoming_doses_section.dart` y `test/features/vaccinations/upcoming_doses_section_test.dart`.

  **Pruebas primero.** Montar la sección aislada. Comprobar ayer, hoy y mañana, empates, fecha ausente, vacío, ordinales, cumplimiento y reaparición tras eliminar. Probar actualización reactiva y fallo aislado con información parcial y total.

  **Implementación.** Mostrar UpcomingDosesSection con rótulo de fecha prevista, vacuna, aviso, reintento y callback de apertura del detalle de origen. Reservar «No hay próximas dosis sin completar» para una consulta completa.

  **Hecho cuando:** La sección mantiene orden cronológico y conserva fechas pasadas sin atribuir estados clínicos. Cada acción identifica la aplicación original. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): show outstanding doses in chronological order [SPEC-003]`.

- [x] **T16 — Conectar Inicio, ficha y rutas de vacunas** · 50 min · [RF-01] [RF-06] [RF-08] [RF-09] [RF-10] [RF-11] [RF-12] [RF-17] [RF-18] [RNF-03] [RNF-04]

  **Depende de.** T12, T13, T14 y T15.

  **Archivos.** Modificar `lib/app/navigation_shell.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/features/pets/presentation/pet_detail_screen.dart`, `test/app/navigation_test.dart`, `test/features/home/home_screen_test.dart` y `test/features/pets/pet_detail_screen_test.dart`. Adaptar en este paso `test/app/accessibility_journey_test.dart` y `test/app/locale_and_lifecycle_test.dart` para compartir la base de prueba.

  **Pruebas primero.** Probar ambos accesos por ID, acciones semánticas independientes, ficha utilizable durante fallo de vacunas, alta y descarte, edición, eliminación y regreso desde una previsión. Comprobar que la barra inferior queda en Inicio y Ajustes.

  **Implementación.** Añadir callbacks hermanos para ficha y vacunas en Inicio. Integrar «Vacunas» y UpcomingDosesSection en la ficha legible. Apilar rutas Material tipadas desde `/pets/:petId/vaccinations` con sufijos `/new`, `/:id` y `/:id/edit`. Desde una previsión abrir directamente el detalle sin insertar el historial.

  **Hecho cuando:** La pila recupera el origen correcto, conserva la identificación y mantiene los recorridos de SPEC-001 y SPEC-002. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `feat(vaccinations): connect vaccination routes to home and pet profiles [SPEC-003]`.

## 4. Aceptación

- [x] **T17 — Verificar el recorrido completo sobre SQLite real** · 45 min · [RF-01] [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-07] [RF-08] [RF-09] [RF-10] [RF-11] [RF-12] [RF-13] [RF-14] [RF-15] [RF-16] [RF-17] [RF-18] [RNF-01] [RNF-02] [RNF-03] [RNF-04] [RNF-05] [RNF-06]

  **Depende de.** T16.

  **Archivos.** Ampliar `test/app/accessibility_journey_test.dart` y `test/app/locale_and_lifecycle_test.dart`. Sin cambios previstos en lib/.

  **Pruebas primero.** Escribir primero un recorrido de KoraApp con archivo temporal compartido. Incluir dos homónimos, ambos accesos, vacío, alta, límites, fecha inválida, duplicado, vínculo, edición, descarte, eliminación, consulta parcial, bloqueo total, fallo de escritura y recuperación. Cerrar y reabrir con el tema elegido.

  **Verificación.** Ejecutar con pantalla estrecha, texto máximo, teclado visible, claro y oscuro, dispositivo en inglés y regreso desde segundo plano. Comprobar en el árbol semántico ordinales, campos, foco, acciones, anuncios de estado y áreas de al menos 48 × 48 dp.

  **Hecho cuando:** El recorrido automatizado conserva los datos confirmados y el aislamiento, sin simular Drift. La semántica queda cubierta en host y la experiencia de lector se contrasta en dispositivo. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `test(vaccinations): cover offline vaccination journeys and semantics [SPEC-003]`.

  **Evidencia de host.** Recorrido de KoraApp con archivo SQLite temporal compartido y reapertura, fallos de lectura y de escritura provocados en SQLite, y comprobaciones de semántica y reanudación con teclado, pantalla estrecha, texto al 200 %, dispositivo en inglés y ambos temas. Formato sin cambios, análisis sin incidencias y 241 pruebas aprobadas.

- [x] **T18 — Validar el recorrido offline en Android con TalkBack** · 40 min · [RF-01] [RF-06] [RF-10] [RF-15] [RF-16] [RF-17] [RF-18] [RNF-01] [RNF-02] [RNF-03] [RNF-04] [RNF-05] [RNF-06]

  **Depende de.** T17 y un dispositivo o emulador Android con TalkBack.

  **Archivos.** Registrar evidencia en specs/spec-003-vaccinations/tasks.md. Reutilizar `test/app/accessibility_journey_test.dart` y `test/app/locale_and_lifecycle_test.dart` sin modificar lib/ ni test/.

  **Pruebas primero.** Preparar los casos manuales y resultados esperados antes de ejecutar. Usar la suite de T17 como referencia. En modo avión recorrer homónimos desde ambos accesos, duplicado deliberado, previsión pasada, confirmación, edición, cancelación, eliminación y reapertura.

  **Verificación.** Ejecutar `flutter run -d <id_android>`. Verificar retorno al origen, persistencia tras interrupción, respuesta con historial extenso, anuncios y orden de foco, texto máximo, teclado visible, idioma distinto del español y temas claro y oscuro. Registrar revisión, dispositivo, Android, resultado por caso e incidencias.

  **Hecho cuando:** Hay evidencia real de cada caso y se cumplen los criterios de aceptación Android. No se exige evidencia de Apple para cerrar esta fase. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `test(vaccinations): record Android vaccination acceptance with TalkBack [SPEC-003]`.

  <a id="t18-evidencia-android"></a>

  **Evidencia Android.** Revisión `942cf52`, ALT LX3 físico, Android 14 (API 34), APK de depuración instalado y abierto con `flutter run`. La persona que ejecutó la prueba manual confirmó el checklist completo («confirmado, todo correcto»). Sin incidencias reportadas. El número de entradas del historial extenso quedó sin declarar.

  | Caso | Resultado confirmado |
  |---|---|
  | 1. Configuración de accesibilidad | Correcto en modo avión con TalkBack, Android en inglés, texto normal y máximo, teclado y temas claro y oscuro. |
  | 2. Homónimos y regreso | Correctos los ordinales, el aislamiento y el retorno a Inicio o a la ficha según el acceso. |
  | 3. Alta y duplicado | Correctos el aviso de fecha inválida, el alta única, la revisión y el guardado deliberado con ordinales. |
  | 4. Previsión y vínculo | Correctos el acceso desde la ficha, la cancelación, la selección y la distinción de fecha prevista y real. |
  | 5. Edición e interrupción | Correctos el borrador y el foco al volver, el descarte y la edición confirmada. |
  | 6. Eliminación y reapertura | Correctos el aviso, la cancelación, la restauración de la previsión y la persistencia offline. |
  | 7. Historial extenso y foco | Correctos el desplazamiento, el orden de foco, el acceso a acciones y los anuncios de estado. |

  **Evidencia de host.** Formato sin cambios, análisis sin incidencias y 241 pruebas aprobadas antes del despliegue.

- [~] **T19 — Validar el recorrido offline en iOS con VoiceOver** · 40 min · [RF-01] [RF-06] [RF-10] [RF-15] [RF-16] [RF-17] [RF-18] [RNF-01] [RNF-02] [RNF-03] [RNF-04] [RNF-05] [RNF-06] · **Diferida a Release v1.0**

  **Depende de.** T17 y la estabilización previa a Release v1.0 con entorno Apple disponible.

  **Archivos.** Solo durante la estabilización registrar evidencia en specs/spec-003-vaccinations/tasks.md. Reutilizar `test/app/accessibility_journey_test.dart` y `test/app/locale_and_lifecycle_test.dart`. Sin cambios previstos en lib/ ni test/.

  **Pruebas primero.** Durante la estabilización preparar los resultados esperados del recorrido de T17, incluidos los dos orígenes, duplicados, previsiones, eliminación, interrupción y reapertura.

  **Verificación.** En esa fase repetir el recorrido offline en iOS con VoiceOver, texto máximo y ambos temas. Registrar revisión, equipo, sistema, resultados y diferencias. Hasta entonces diferir toda configuración Apple, compilación y QA en iOS.

  **Hecho cuando:** En Release v1.0 se documentan los resultados de VoiceOver y persistencia. Mantener la marca diferida hasta esa validación. En la fase diferida, ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `test(vaccinations): record iOS vaccination acceptance with VoiceOver [SPEC-003]`.

- [x] **T20 — Cerrar la trazabilidad y la aceptación de SPEC-003** · 20 min · [RNF-06]

  **Depende de.** T01 a T18 completadas. T19 permanece diferida y no bloquea este cierre.

  **Archivos.** Actualizar exclusivamente specs/spec-003-vaccinations/tasks.md. Contrastar specs/spec-003-vaccinations/spec.md y specs/spec-003-vaccinations/plan.md con los archivos de lib/ y test/ inventariados en T01–T17, sin modificarlos.

  **Pruebas primero.** Preparar una lista de control con los 18 RF, seis RNF, siete clarificaciones y cinco criterios de finalización. Verificar en ambos sentidos etiquetas, dependencias, pruebas reales y evidencia Android. Distinguir cobertura documentada de resultados ejecutados.

  **Verificación.** Comprobar los commits atómicos de las tareas activas, revisar alcance y ausencia de credenciales, adjuntar el resultado de host y enlazar la evidencia de T18 en esta tarea. Dejar T19 identificada como diferida sin contabilizarla como ejecutada.

  **Hecho cuando:** Cada requisito dispone de prueba o recorrido activo verificable, la matriz coincide con las casillas y queda registrada la validación Android sin adelantar la de iOS. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Completar el cierre común y registrar `docs(vaccinations): close SPEC-003 requirements traceability [SPEC-003]`.

  **Resultado de la auditoría.** Los 18 RF y los seis RNF de la especificación coinciden con la trazabilidad técnica del plan y con la matriz de tareas en ambos sentidos. Se verificaron las dependencias de T01–T18, sus 18 commits atómicos con `tasks.md` y los 20 archivos de pruebas vigentes del inventario. T19 sigue diferida a Release v1.0.

  **Evidencia por requisito.** Los números de caso remiten al [recorrido Android de T18](#t18-evidencia-android). La suite de host aporta las variantes de borde y los fallos reproducibles.

  | Requisitos | Comprobación automatizada | Evidencia en Android |
  |---|---|---|
  | RF-01, RF-18 | Navegación, identidad semántica y recorrido integrado | T18, casos 2 y 3 |
  | RF-02 | Historial, proveedores y recorrido integrado sobre SQLite | T20, historial vacío confirmado |
  | RF-03, RF-04, RF-05, RF-14 | Borrador y formulario, límites, fechas civiles y observaciones | T18, casos 3, 4 y 5 |
  | RF-06, RF-15 | Controlador del formulario, alta atómica y coincidencias | T18, caso 3 |
  | RF-07, RF-08, RF-17 | Migraciones, orden de historial, detalle y próximas dosis | T18, casos 4, 6 y 7 |
  | RF-09, RF-11 | Edición y descarte en controlador, formulario y navegación | T18, casos 4 y 5 |
  | RF-10, RF-16 | Eliminación y vínculos en reglas, repositorio y pantallas | T18, casos 4 y 6 |
  | RF-12, RF-13 | Lectura parcial y bloqueada, fallos y reintentos con SQLite | T20, lectura y escritura con datos de prueba controlados |
  | RNF-01, RNF-05 | Migraciones, integridad, reversión y reapertura en SQLite | T18, casos 2, 4 y 6, y T20, recuperación de escritura |
  | RNF-02 | Estados pendientes y pulsaciones repetidas en controladores y widgets | T18, casos 3 y 7, y T20, fallo de escritura |
  | RNF-03, RNF-04 | Semántica, temas, escala, foco e idioma en el recorrido de KoraApp | T18, casos 1 a 7 |
  | RNF-06 | Verificaciones de host, revisión de alcance y regeneración reproducible | APK Android instalado y ejecutado en T18 y T20 |

  **Clarificaciones.** Se comprobaron los siete acuerdos sobre campos y límites, fechas admitidas, duplicados, cumplimiento manual, orden de previsiones, accesos e identificación y tratamiento de filas ilegibles. La tabla anterior vincula cada acuerdo con sus pruebas y con la evidencia Android correspondiente.

  **Criterios de finalización.**

  1. Operaciones offline, ambos accesos y persistencia tras reapertura verificados en el recorrido integrado y en T18.
  2. Límites, fechas civiles, nacimiento y coincidencias verificados en host. La fecha inválida y el duplicado se comprobaron también en T18.
  3. Orden de previsiones y continuidad verificados en reglas, repositorio y pantallas. La distinción de fechas, la cancelación, el vínculo y la restauración se comprobaron en T18.
  4. Espera, vacío, fallos, aislamiento y recuperación verificados en host. La interrupción y reapertura se comprobaron en T18. T20 complementó la evidencia Android con fallos controlados.
  5. TalkBack, ordinales, texto máximo, español con Android en inglés y ambos temas confirmados en T18.

  **Evidencia Android complementaria.** Revisión `d0cfdc6`, Medium Phone x86_64, Android 17 (API 37), APK de depuración en modo avión. Se usó una instalación nueva con tres fichas ficticias y automatización de la interfaz mediante ADB.

  - **RF-02.** Una ficha sin aplicaciones mostró el historial vacío confirmado.
  - **RF-12.** Una fecha civil imposible junto a una aplicación legible mostró el aviso y permitió abrir el alta. Una ficha con todas sus entradas ilegibles mantuvo el registro bloqueado tras pulsar «Reintentar». Las filas originales permanecieron en SQLite.
  - **RF-13.** Un trigger de SQLite rechazó el alta con la observación de prueba «Bloquear». La pantalla mostró «No se guardó la vacuna» y conservó los valores del formulario. Tras corregir la observación se guardó una sola aplicación. La consulta directa confirmó que se conservaron la previsión original, ambas filas ilegibles y el aislamiento entre fichas.

  **Verificaciones de cierre.** `dart run build_runner build` y `flutter gen-l10n` sin diferencias de código versionado. Formato sin cambios en 82 archivos, análisis sin incidencias y 241 pruebas aprobadas. Los dos tests de migración emitieron avisos de Drift al abrir conexiones múltiples en escenarios de bloqueo y reintento. Se revisaron el alcance, el árbol de trabajo y la ausencia de archivos de credenciales en los commits auditados.

## 5. Trazabilidad

Las etiquetas de cada casilla se reflejan en esta matriz. Los 18 RF y los 6 RNF tienen cobertura activa sin depender de la tarea diferida. T17 comprueba el recorrido integrado y T20 audita la matriz completa.

| RF / RNF | Tareas |
|---|---|
| RF-01 | T16, T17, T18, T19 `[~]` |
| RF-02 | T05, T09, T12, T17 |
| RF-03 | T03, T07, T10, T13, T17 |
| RF-04 | T03, T06, T07, T10, T13, T17 |
| RF-05 | T03, T06, T07, T10, T13, T17 |
| RF-06 | T06, T10, T13, T16, T17, T18, T19 `[~]` |
| RF-07 | T02, T04, T05, T09, T12, T17 |
| RF-08 | T05, T09, T14, T15, T16, T17 |
| RF-09 | T04, T07, T10, T13, T14, T16, T17 |
| RF-10 | T04, T08, T11, T14, T16, T17, T18, T19 `[~]` |
| RF-11 | T10, T11, T13, T14, T16, T17 |
| RF-12 | T05, T06, T07, T08, T09, T12, T14, T15, T16, T17 |
| RF-13 | T06, T07, T08, T10, T11, T13, T14, T17 |
| RF-14 | T03, T07, T10, T13, T17 |
| RF-15 | T04, T06, T07, T10, T13, T17, T18, T19 `[~]` |
| RF-16 | T02, T04, T06, T07, T08, T10, T11, T13, T14, T15, T17, T18, T19 `[~]` |
| RF-17 | T04, T05, T08, T09, T15, T16, T17, T18, T19 `[~]` |
| RF-18 | T04, T09, T12, T14, T15, T16, T17, T18, T19 `[~]` |
| RNF-01 | T02, T03, T06, T08, T17, T18, T19 `[~]` |
| RNF-02 | T09, T10, T11, T12, T13, T14, T17, T18, T19 `[~]` |
| RNF-03 | T01, T12, T13, T14, T15, T16, T17, T18, T19 `[~]` |
| RNF-04 | T01, T12, T13, T14, T15, T16, T17, T18, T19 `[~]` |
| RNF-05 | T02, T04, T05, T06, T07, T08, T09, T17, T18, T19 `[~]` |
| RNF-06 | T17, T18, T19 `[~]`, T20 |

**Validación por plataforma.**

| Plataforma | Estado | Tareas | Evidencia exigida |
|---|---|---|---|
| Host | Activa | T01–T18 y T20 | Prueba específica o lista de control, generación aplicable, formato, análisis y suite completa. |
| Android | Activa | T18 y revisión en T20 | Emulador o dispositivo, modo avión, TalkBack, temas y texto máximo. Registrar resultados por caso y revisión. |
| iOS | `[~]` **Diferida a Release v1.0** | T19 | Configuración nativa exclusiva de Apple y toda validación en iOS, incluido VoiceOver, durante la estabilización previa al release. |
