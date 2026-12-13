# SPEC-003 · Plan técnico de registro e historial de vacunas

**Estado:** APPROVED

**Referencia funcional.** [SPEC-003 aprobada](spec.md) en `043cdbfa9b68e74c1a8637b81765457cfb2ea011`, rama `feat/spec-003-vaccinations`. La base implementada es SPEC-002 con Drift v2. Este documento describe cambios futuros. La implementación requiere tareas pendientes que cubran cada cambio.

## 1. Constitución y arquitectura

Kora guardará cada aplicación en el dispositivo. El historial y «Próximas dosis» serán dos vistas del mismo conjunto de datos por mascota. Una relación explícita entre aplicaciones conservará la previsión original y permitirá revertir su cumplimiento sin perder el carné.

| Principios de la [Constitución](../../docs/constitution.md) | Aplicación |
|---|---|
| 1–3 · Stack, SDD y capas | Dart, Flutter, Riverpod y Drift actuales. Dominio puro para las reglas, repositorio para SQLite y controladores para coordinar la interacción. Los widgets no consultan SQL ni red. |
| 4–5 · Persistencia y pruebas | Escrituras locales transaccionales, observación reactiva y SQLite real en las pruebas. Sin cuenta, respaldo ni sincronización en esta entrega. |
| 6–7 · Avisos y pautas | La fecha manual se conserva como dato civil. Sin avisos, permisos, recurrencias, cálculo de refuerzos ni interpretación clínica. |
| 8–9 · Idioma y plataformas | Identificadores, código, SQL, pruebas y commits en inglés. Todo texto y anuncio en español desde ARB. Implementación compartida compatible con Android e iOS. Validación móvil activa solo en Android. |

**Dependencias.** Se conserva `pubspec.yaml` con Dart ^3.14.2, Flutter, `flutter_riverpod` ^3.5.0, `drift` ^2.35.4, `flutter_localizations`, `intl`, `material_ui` y `path_provider`. Bastan `drift_dev`, `build_runner` y `flutter_test` existentes. No se agregan paquetes, generadores de Riverpod, Freezed, permisos, cambios nativos ni migraciones de Supabase.

### Mapa de archivos

Cada nombre se resuelve respecto a la carpeta de su fila. Los archivos de pruebas se detallan en la sección 6.

| Carpeta | Operación y archivos | Responsabilidad |
|---|---|---|
| `lib/core/storage/` | Crear `vaccination_tables.drift`. Modificar `app_database.dart` y regenerar `app_database.g.dart`. | Importar `pet_tables.drift` desde el nuevo archivo para resolver las referencias. Añadirlo a los includes de AppDatabase. Reutilizar `database_connection.dart`, la sesión privada y el archivo `kora.sqlite`. |
| `lib/features/vaccinations/domain/` | Crear `vaccination.dart`, `vaccination_draft.dart`, `vaccination_rules.dart` y `vaccination_repository.dart`. | Entidades y proyecciones, validación, coincidencias y continuidad, contratos y resultados tipados. |
| `lib/features/vaccinations/data/` | Crear `drift_vaccination_repository.dart`. | Único acceso al historial, lectura tolerante por fila y escrituras transaccionales. |
| `lib/features/vaccinations/presentation/` | Crear `vaccination_providers.dart`, `vaccination_form_controller.dart` y `vaccination_delete_controller.dart`. | Consultas compartidas por mascota, borrador por ruta y confirmación de eliminación. |
| `lib/features/vaccinations/presentation/` | Crear `vaccination_history_screen.dart`, `vaccination_detail_screen.dart`, `vaccination_form_screen.dart`, `upcoming_doses_section.dart`, `vaccination_identity.dart` y `vaccination_dialogs.dart`. | Historial, detalle, alta y edición compartidas, previsiones, etiquetas accesibles y diálogos. |
| `lib/app/` | Modificar `app_providers.dart` y `navigation_shell.dart`. | Inyectar repositorio, abrir rutas Material con argumentos tipados y mantener la pila de origen. |
| `lib/features/home/presentation/` | Modificar `home_screen.dart`. | Separar abrir ficha y abrir vacunas en cada fila. Reutilizar `home_controller.dart`. |
| `lib/features/pets/presentation/` | Modificar `pet_detail_screen.dart`. | Integrar el acceso y las próximas dosis cuando haya una ficha legible. |
| `lib/l10n/` | Modificar `app_es.arb`. Regenerar `app_localizations.dart` y `app_localizations_es.dart`. | Textos, plurales y etiquetas de TalkBack. |

## 2. Persistencia local y migración

### Esquema v3

Se conservan sin cambios `storage_probe`, `appearance_preference` y `pets`. Las dos tablas nuevas empiezan vacías. Todo campo obligatorio exige valor explícito salvo los identificadores autogenerados. Los opcionales usan `DEFAULT NULL`.

| Tabla | Columna | Tipo y restricciones |
|---|---|---|
| `vaccinations` | `id` | INTEGER PRIMARY KEY AUTOINCREMENT. Orden estable de alta aun después de editar o eliminar. |
| | `pet_id` | INTEGER NOT NULL REFERENCES pets(id) ON DELETE RESTRICT ON UPDATE RESTRICT. |
| | `name` | TEXT NOT NULL, tipo de almacenamiento texto y `length(trim(name)) > 0`. |
| | `applied_on` | TEXT NOT NULL, fecha civil canónica. |
| | `next_due_on` | TEXT opcional, fecha civil canónica. Si existe debe ser estrictamente mayor que `applied_on`. |
| | `notes` | TEXT opcional. Si existe debe ser texto no vacío tras recortar espacios. |
| `vaccination_completions` | `pet_id` | INTEGER NOT NULL, compartido por las dos referencias compuestas. |
| | `source_id` | INTEGER NOT NULL, aplicación que contiene la previsión. |
| | `actual_id` | INTEGER NOT NULL, aplicación que la persona identificó como cumplimiento. |

- En ambas fechas aplicar `CHECK` de tipo texto y patrón GLOB `[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]`, admitiendo NULL solo en la opcional. El dominio valida calendario y grafemas. La comparación léxica usa el formato fijo `YYYY-MM-DD`.
- En `vaccinations`, declarar `UNIQUE(pet_id, id)` como clave padre compuesta y crear `idx_vaccinations_pet_history` sobre `(pet_id, applied_on DESC, id DESC)`. No imponer unicidad de nombre y fecha. Las búsquedas de coincidencias y el orden de próximas dosis operan sobre el historial ya leído.
- En `vaccination_completions`, declarar `PRIMARY KEY(pet_id, source_id)`, `UNIQUE(pet_id, actual_id)` y `CHECK(source_id <> actual_id)`. Ambas parejas referencian `vaccinations(pet_id, id)` con `ON DELETE RESTRICT ON UPDATE RESTRICT`. Los índices de estas claves sirven para consultar en ambos sentidos. Una aplicación puede cumplir una previsión y originar la siguiente. No duplicar estado, nombre ni fecha real en la relación.
- Cada vínculo requiere en dominio una previsión existente, nombres equivalentes y `source.appliedOn < actual.appliedOn`. Esta última condición impide ciclos. No se compara la fecha real con la prevista para decidir si se admite el vínculo.

### MigrationStrategy en AppDatabase

1. Subir `schemaVersion` a 3. Mantener la protección de `DatabaseSession` contra archivos existentes sin versión. En `beforeOpen`, fuera de transacción y para cada conexión, ejecutar `PRAGMA foreign_keys = ON` y comprobar que devuelve 1 al consultarlo. Un fallo impide entregar la sesión. Ningún paso de migración requiere insertar relaciones.
2. En `onCreate`, una transacción ejecuta `migrator.createAll()`, que incluye el índice y la semilla existente de `storage_probe(1, 0)`. Comprobar `PRAGMA foreign_key_check` sin filas y fijar `PRAGMA user_version = 3` dentro de la transacción. No insertar una apariencia por defecto.
3. En `onUpgrade`, admitir únicamente `to == 3 && (from == 1 || from == 2)`. Rechazar cualquier otra transición antes de escribir. Usar una sola transacción para todos los pasos hasta v3.
4. Desde v1 ejecutar `_validateV1()` existente, crear `pets` con `migrator.createTable(pets)` y retirar únicamente `initial_registry_state`. Continuar sin confirmar una versión intermedia. Desde v2 omitir esos pasos.
5. Verificar la base v2 resultante con `_validateV2()`. Comparar las tres tablas de usuario y sus definiciones en `sqlite_schema` con las definiciones congeladas de v2, excluyendo objetos internos de SQLite. Verificar la fila única de sondeo con id 1 y bit 0 o 1. No validar ni reescribir valores de usuario durante la migración. Conservar preferencias ausentes o desconocidas, marcas de tiempo, identificadores, secuencia de mascotas, fotos y miniaturas byte por byte.
6. Ejecutar en orden `migrator.createTable(vaccinations)`, `migrator.createTable(vaccinationCompletions)` y `migrator.createIndex(idxVaccinationsPetHistory)`. Verificar las claves foráneas y escribir `PRAGMA user_version = 3` al final. Reservar `createAll()` para altas nuevas.
7. Propagar cualquier error de estructura, DDL, comprobación o confirmación. Revertir toda la transacción, cerrar la conexión fallida y conservar el archivo para «Reintentar» en el arranque de SPEC-001. No borrar ni recrear bases desconocidas. Los datos ilegibles de una base ya migrada se tratan por historial, sin bloquear por ello el arranque global.

## 3. Dominio y contratos de acceso

**Datos.** `Vaccination` es inmutable con `id, petId, name, appliedOn, nextDueOn?, notes?`. `VaccinationCompletion` contiene `petId, sourceId, actualId`. `VaccinationDraft` conserva los cuatro textos originales. La validación produce valores canónicos o errores por campo. `VaccinationSnapshot` contiene entradas legibles, relaciones, ordinales, previsiones ordenadas y cantidad ilegible. Identificar siempre por ID dentro de la mascota. El ordinal es una etiqueta derivada.

**Reglas puras.** Recortar extremos antes de contar grafemas con la función inyectada `text.characters.length`. Admitir nombre de 1 a 80 y notas de hasta 500, convirtiendo notas y próxima fecha vacías en NULL. Conservar el borrador íntegro ante error. Comparar nombres mediante `trim().toLowerCase()` en Dart, conservando tildes y espacios internos. No reutilizar la ordenación de mascotas para comparar vacunas.

Exigir formato canónico y verificar año, mes y día por reconstrucción y comparación exacta de componentes como en `PetDraft`. Leer el día local inyectado al guardar y consultar el nacimiento vigente. Aceptar ambos extremos, impedir aplicación futura y exigir próxima fecha posterior a la aplicada aunque ya haya pasado. Al leer registros guardados verificar validez intrínseca sin volver a aplicar el reloj ni el nacimiento actual. Evitar conversiones de zona horaria.

### VaccinationRepository

| Operación | Contrato |
|---|---|
| `watchHistory(int petId) → Stream<VaccinationSnapshot>` | Una consulta observada con `readsFrom` de las dos tablas nuevas. Seleccionar por mascota y ordenar por `applied_on DESC, id DESC`. Usar uniones izquierdas con los vínculos de origen y destino por mascota e ID. Resolver el detalle desde el mismo resultado. |
| `create(petId, draft, decisions)` | Validar y devolver una pregunta o insertar la aplicación y, si se confirmó, la relación. Devolver el ID tras confirmar. |
| `update(petId, original, draft, decisions)` | Comparar la versión original con la vigente, excluir la propia entrada al buscar duplicados y evaluar los dos extremos de cada vínculo afectado. Solo modificar esa aplicación y los vínculos cuya retirada se confirme. |
| `delete(petId, original, decisions)` | Devolver primero los efectos a confirmar. Tras confirmación vigente, retirar los vínculos que tocan el ID y eliminar únicamente esa entrada. |

Las tres mutaciones devuelven `Future<VaccinationWriteResult>`. Modelar variantes selladas de éxito, datos inválidos, pregunta pendiente, conflicto por datos cambiados, registro ausente, lectura bloqueada y fallo de almacenamiento. `VaccinationDecisions` conserva por intento las respuestas y las entradas a las que se refieren. Diferenciar previsión aún sin elegir, omitir explícitamente y elegir un ID.

**Lectura parcial.** Decodificar `QueryRow.data` individualmente, validar tipos, fechas y textos, y comprobar las referencias en una segunda pasada. Si un vínculo no se puede verificar, identificar sus extremos afectados como ilegibles y conservarlos sin modificaciones. No considerar pendiente una previsión cuya relación se desconozca. Calcular ordinales entre entradas legibles por nombre normalizado y fecha aplicada, en orden de historial. Filtrar para la ficha las previsiones sin completar y ordenar por próxima fecha ascendente, luego fecha aplicada e ID descendentes.

**Escritura y confirmaciones.** Cada llamada abre una transacción corta, relee mascota, historial y relaciones, y verifica las decisiones antes de escribir. Devolver la pregunta sin cambios y terminar la transacción antes de mostrar el diálogo. Al contestar, repetir la comprobación. Si cambian candidatos, duplicados o efectos, descartar las respuestas obsoletas y presentar el resultado actualizado. Si cambió el registro editado, conservar el borrador y exigir revisión antes de sobrescribir.

1. Bloquear cambios ante fallo total, mascota ausente o historial sin entradas legibles salvo vacío confirmado. Con lectura parcial permitir operaciones con las entradas legibles y advertir de la cobertura limitada. Nunca corregir automáticamente datos ilegibles.
2. Comprobar duplicados en alta y edición. Si se continúa en el alta, ofrecer solo aplicaciones anteriores del mismo nombre con previsión disponible. Incluir ambas fechas y ordinales. Aceptar una sola elección u omisión. La nueva aplicación puede llevar otra previsión independiente.
3. En edición evaluar cada vínculo por separado. Cambio de nombre incompatible o pérdida del orden estricto rompe la relación correspondiente. Cambiar o quitar una fecha prevista completada afecta a su vínculo saliente. Explicar juntos los efectos y solicitar confirmación. Cancelar conserva el borrador. Los cambios compatibles mantienen el vínculo y la fecha real se obtiene de la aplicación actualizada.
4. Al eliminar una aplicación intermedia A → B → C, quitar ambos vínculos de B. A recupera su previsión y C permanece como aplicación independiente. No enlazar A con C. Eliminar una relación nunca elimina por sí mismo otra aplicación.
5. Usar escrituras Drift que notifiquen las tablas afectadas. Comprobar filas afectadas por mascota e ID y lanzar error dentro de la transacción ante una discrepancia. Traducir el fallo tras revertir. Publicar éxito únicamente tras el commit. Reiniciar las confirmaciones al modificar el borrador y exigir una nueva confirmación al reintentar eliminar.

## 4. Riverpod y estados

- `vaccinationRepositoryProvider` inyecta `DriftVaccinationRepository` con `databaseSessionProvider.open`, contador de grafemas y `DateTime.now`, siguiendo el patrón de mascotas. Sin generadores de Riverpod.
- `vaccinationHistoryProvider(petId)` usa `StreamProvider.autoDispose.family` con reintento automático desactivado. `vaccinationDetailProvider((petId, id))` y `upcomingDosesProvider(petId)` son familias derivadas que comparten esa suscripción. `vaccinationIdentityProvider(petId)` selecciona la entrada de `homeControllerProvider` con la especie y ordinal de SPEC-002. La ficha mantiene `petDetailProvider`. No abrir un historial por cada fila de Inicio.
- `vaccinationFormControllerProvider` usa `NotifierProvider.autoDispose.family` con instancia única por ruta, mascota y original opcional. Mantiene borrador, errores, cambios pendientes, pregunta activa, respuestas y fase de escritura. `vaccinationDeleteControllerProvider` aísla la confirmación y el progreso del detalle. Ignorar envíos repetidos y resultados de rutas cerradas. Consumir cada diálogo y navegación una sola vez mediante escucha de transiciones.
- El flujo será vista → controlador → repositorio → transacción → emisión Drift → historial, detalle y ficha. Conservar el formulario durante la escritura. Tras el éxito cerrar solo la ruta correspondiente. No modificar listas de forma optimista. Distinguir la eliminación propia de una desaparición inesperada.
- Mostrar espera al iniciar la consulta. Un conjunto vacío sin errores habilita el alta. Un resultado parcial conserva acciones legibles con aviso y «Reintentar». Una excepción o solo filas ilegibles bloquea las mutaciones y conserva la ficha. Un detalle ausente permite volver. Invalidar únicamente el proveedor afectado al reintentar. Evitar que datos anteriores habiliten cambios durante un fallo total.

## 5. Navegación, interfaz y localización

### Rutas Material

`NavigationShell` conserva Inicio y Ajustes. Inyectar callbacks en `HomeScreen` y `PetDetailScreen`. Usar `Navigator.push`, `MaterialPageRoute` y `RouteSettings` con argumentos tipados. Sustituir los segmentos por IDs. La pila real determina el retorno, sin recrear Inicio ni añadir una barra inferior en las rutas de vacunas.

| Entrada y ruta | Jerarquía y retorno |
|---|---|
| Inicio o `/pets/:petId` | Dos acciones semánticas hermanas por fila para ficha y vacunas, fuera del `ExcludeSemantics` de la identidad. La ficha legible incorpora «Vacunas» y `UpcomingDosesSection` junto a sus datos, conservando «Editar mascota». |
| `/pets/:petId/vaccinations` | `VaccinationHistoryScreen → Scaffold → SafeArea → ListView.builder` con cabecera de identidad, acción de alta, estado y filas cronológicas. Volver recupera Inicio o la ficha. |
| `/pets/:petId/vaccinations/new` | `VaccinationFormScreen → SectionLayout → Form`. Alta vacía. Guardar o descartar devuelve al historial. |
| `/pets/:petId/vaccinations/:id` | `VaccinationDetailScreen → SectionLayout` con identidad, datos y acciones. Se abre desde historial o previsiones de la ficha. Volver o completar la eliminación recupera la lista de origen. |
| `/pets/:petId/vaccinations/:id/edit` | Mismo formulario precargado. Guardar o descartar devuelve al detalle. |

Usar `PopScope` para botón y gesto de volver. Sin cambios salir directamente. Con cambios ofrecer «Seguir editando» o «Descartar cambios». Durante escritura impedir salida. Cerrar una pregunta sin elegir devuelve al formulario. Mantener el contenido al cambiar de tema y asociar cada error con su campo. Usar `StatusPanel` para esperas y recuperación.

### Diseño y accesibilidad

Aplicar la guía `.agents/skills/frontend-design/SKILL.md` al carné de cada mascota. Dar prioridad a la fecha aplicada en el historial y a la prevista en la ficha. Alinear al inicio y agrupar por proximidad, con fechas rotuladas y divisores entre entradas. Evitar columnas fijas que recorten nombres u ordinales.

```text
Ficha de Luna                 Historial de Luna
Gato, 2 de 2                  Gato, 2 de 2
Vacunas                       Registrar vacuna
Próximas dosis                Triple · 1 de 2
10 de julio · Triple          Aplicada el 10 de enero
                              Próxima dosis el 10 de julio
```

Usar los roles Material 3 de `KoraTheme`. Referencias claro/oscuro para superficie #FAF9FD/#201E28, texto #252332/#F3EFF9 y primario #5F4393/#D5BCFF. Usar el rol de error con texto. Reutilizar Roboto local y `DesignTokens` con títulos 28/36, subtítulos 20/28, cuerpo y acciones 16/24, margen horizontal 20 y espacios 4–32. Objetivos mínimos de 48 × 48 dp. Mantener desplazamiento vertical y acciones apilables con texto máximo.

Exponer a TalkBack encabezados, mascota, especie, ordinales y fechas diferenciadas. Separar las acciones de la fila. Anunciar una vez esperas, errores y cambios de estado. Etiquetar campos obligatorios y selecciones. Al cerrar un diálogo restaurar el foco al control correspondiente. Nunca depender solo del color.

### Catálogo español

Reutilizar `retry`, `petBack`, `petSave`, `petSaving`, `petKeepEditing`, `petDiscard`, `petUnknown`, `petRequiredField`, `petRequiredError`, `petLengthError`, `petInvalidDate`, `petFutureDate`, `petRowLabel` y `petSpeciesOrdinal`. Añadir las claves siguientes a `app_es.arb` con prefijo literal `vaccination` seguido del sufijo indicado. Mantener etiquetas completas en ARB, parámetros String e índices y cantidades int con metadatos ICU.

| Sufijos en orden | Mensajes correspondientes |
|---|---|
| History, Open, Register, Detail, Edit | «Vacunas», «Vacunas de {pet}», «Registrar vacuna», «Detalle de vacuna», «Editar» |
| Loading, Empty, Upcoming, NoUpcoming | «Cargando…», «Aún no hay vacunas registradas para esta mascota», «Próximas dosis», «No hay próximas dosis sin completar» |
| Name, AppliedInput, DueInput, Notes | «Nombre de la vacuna», «Fecha de aplicación (AAAA-MM-DD)», «Próxima dosis (AAAA-MM-DD)», «Observaciones» |
| Applied, Due, Completed, Actual, Ordinal | «Aplicada el {date}», «Próxima dosis prevista para {date}», «Completada», «Fecha real de aplicación {date}», «{name}, {position} de {total}» |
| BeforeBirth, DueInvalid, NotesLength | «La aplicación no puede ser anterior al nacimiento», «La próxima dosis debe ser posterior a la aplicación», «Usa hasta 500 caracteres» |
| Duplicate, Review, SaveAnyway | «Ya hay una vacuna con ese nombre y fecha», «Revisar», «Guardar de todas formas» |
| Match, Candidate, Link, Skip | «¿Corresponde a una dosis prevista?», «{name}, aplicada el {applied}, prevista para {due}», «Marcar como completada», «Continuar sin vincular» |
| DeleteTitle, Delete, Cancel, Deleting | «¿Eliminar {name} del {date} de {pet}?», «Eliminar», «Cancelar», «Eliminando…» |
| Unlink, RestoreDue, KeepActual, ConfirmChange | «Se desvincularán estas aplicaciones», «La previsión del {date} volverá a Próximas dosis», «Se conservará la aplicación del {date}», «Confirmar cambios» |
| Partial, Limited, ReadFailed, Missing | «Historial incompleto» con plural ICU de {count} entradas ilegibles, «Solo se comprobarán las coincidencias de las entradas disponibles», «No se pudo consultar el historial», «No se encontró la aplicación» |
| SaveFailed, DeleteFailed, Changed, Discard | «No se guardó la vacuna», «No se eliminó la vacuna», «El historial cambió. Revisa los datos», «¿Descartar los cambios de esta vacuna?» |

Formatear fechas visibles con localización española y año completo. Mantener la entrada manual canónica de SPEC-002. Usar el nombre con ordinal en los parámetros de las confirmaciones cuando corresponda.

## 6. Pruebas y validación Android-First

Cada fila identifica archivos futuros bajo la carpeta indicada. Conservar todas las comprobaciones anteriores que sigan vigentes. Prohibido simular consultas de Drift.

| Carpeta | Archivos y operación | Cobertura |
|---|---|---|
| `test/core/storage/` | Renombrar y adaptar `schema_v2_test.dart` a `schema_v3_test.dart` y `migration_v1_to_v2_test.dart` a `migration_v1_to_v3_test.dart`. Modificar `database_reopen_test.dart`. | Esquema nuevo, semilla única, restricciones, índice, v1 directa, reapertura, rechazo de bases desconocidas y versión futura 4 en lugar de 3. |
| `test/core/storage/` | Añadir `fixtures/schema_v2.sql` y `migration_v2_to_v3_test.dart`. Reutilizar `fixtures/schema_v1.sql`. | Congelar el DDL de v2 desde SQLite en la revisión base, conservar datos y comprobar reversión. |
| `test/features/vaccinations/` | Crear `vaccination_draft_test.dart` y `vaccination_rules_test.dart`. | Límites 0/1/80/81 y 500/501, grafemas compuestos, espacios, fechas imposibles, nacimiento conocido o ausente, hoy, cambio de zona, bisiesto, fin de mes y año. Duplicados, desempates, ordinales, selección u omisión, cumplimiento anticipado o tardío, cadenas y desvinculación. |
| `test/features/vaccinations/` | Crear `drift_vaccination_repository_test.dart` y `vaccination_reopen_test.dart`. | SQLite real, aislamiento por mascota, emisiones confirmadas, integridad, errores parciales y totales, confirmación obsoleta, eliminación intermedia y persistencia offline. |
| `test/features/vaccinations/` | Crear `vaccination_providers_test.dart`, `vaccination_form_controller_test.dart` y `vaccination_delete_controller_test.dart`. | ProviderContainer aislado, consultas compartidas, invalidación, dobles pulsaciones, cancelación, conservación de borrador, reintento y cierre de ruta. |
| `test/features/vaccinations/` | Crear `vaccination_history_screen_test.dart`, `vaccination_detail_screen_test.dart`, `vaccination_form_screen_test.dart` y `upcoming_doses_section_test.dart`. | Espera, vacío, parcial, fallo, campos y diálogos, fechas prevista y real, gesto de volver, confirmación de efectos y actualización sin recarga manual. |
| `test/features/home/` y `test/features/pets/` | Modificar respectivamente `home_screen_test.dart` y `pet_detail_screen_test.dart`. | Dos acciones independientes por mascota, ficha utilizable ante error de vacunas y nuevos callbacks. |
| `test/app/` | Modificar `navigation_test.dart`, `accessibility_journey_test.dart` y `locale_and_lifecycle_test.dart`. | Ambos orígenes, regreso directo a ficha desde una previsión, sin barra en rutas secundarias, lectores de pantalla, texto máximo, temas, idioma y borrador al reanudar. Compartir la base de pruebas entre los repositorios de mascotas y vacunas. |

**SQLite y migraciones.** Usar `NativeDatabase.memory()` para esquema, repositorios y restricciones. Comprobar `foreign_keys = 1`, rechazo de relaciones cruzadas, duplicidad de extremos y autorreferencia. Insertar datos que superen el formato SQL pero sean ilegibles en dominio, por ejemplo una fecha inexistente. Verificar que una, varias o todas las filas afectadas se conservan. Forzar un fallo de inserción del vínculo con un trigger de prueba que aborte la operación y comprobar que tampoco se añadió la aplicación. Comprobar también reversión de una eliminación tras retirar vínculos.

En directorios temporales, abrir las bases congeladas v1 y v2 con la sesión real, cerrar y reabrir. Comparar tablas, índices, claves, versión y semilla con una instalación nueva. Probar preferencia ausente, conocida y desconocida, bit de sondeo y marca temporal exactos, varias mascotas homónimas, campos nulos, nacimiento, ambas imágenes y siguiente ID tras un hueco. Comprobar que una ficha ilegible no impide migrar las demás. Repetir ambas rutas con esquema inválido y fallo de commit provocado por un lector concurrente en modo DELETE con espera cero, como en SPEC-002. Inspeccionar sin migraciones la versión y los datos originales, ausencia de objetos v3 y conservación del marcador si se partió de v1. Liberar el bloqueo y verificar el reintento.

**Host durante la implementación.** Tras cambiar tablas o providers ejecutar `dart run build_runner build --delete-conflicting-outputs`. Para ARB ejecutar `flutter gen-l10n`. Revisar los generados. Ejecutar `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `flutter test --no-pub`. Exigir formato limpio, cero incidencias y suite completa en verde.

**Aceptación móvil.** Compilar, ejecutar y validar exclusivamente en Android mediante `flutter run -d <id_android>` en dispositivo o emulador. En modo avión comprobar ambos orígenes, mascotas homónimas, duplicado deliberado, previsión pasada, cumplimiento, eliminación y reapertura. Repetir con TalkBack, tamaño normal y máximo, tema claro y oscuro, teclado visible y dispositivo en otro idioma. Verificar orden de foco, acciones alcanzables y anuncios sin repetición. Diferir configuración exclusiva de Apple, Xcode, CocoaPods, simulador, dispositivo iOS y VoiceOver a la estabilización previa a Release v1.0.

## 7. Trazabilidad técnica

| Requisito | Componente técnico | Comprobación principal |
|---|---|---|
| RF-01 | NavigationShell y pila de rutas Material | Regreso al origen desde cada acceso. |
| RF-02 | VaccinationHistoryScreen y VaccinationSnapshot | Vacío solo tras lectura completa. |
| RF-03 | VaccinationDraft | Nombre obligatorio y límites por grafema. |
| RF-04 | VaccinationDraft y lectura de nacimiento en repositorio | Extremos inclusivos, historial conservado tras corregir nacimiento. |
| RF-05 | VaccinationDraft y VaccinationFormScreen | Retirar, revalidar y admitir previsiones históricas. |
| RF-06 | VaccinationFormController y create | Alta única tras pulsaciones repetidas. |
| RF-07 | Índice de historial y VaccinationSnapshot | Orden descendente con empate estable. |
| RF-08 | vaccinationDetailProvider y VaccinationDetailScreen | Detalle completo, fecha ausente y fechas prevista y real. |
| RF-09 | update y flujo observado | Edición sin duplicar, reordenación y actualización de la ficha. |
| RF-10 | VaccinationDeleteController y delete | Cancelación, confirmación y efectos sobre relaciones. |
| RF-11 | PopScope y VaccinationFormController | Volver, descartar, conservar y bloquear durante escritura. |
| RF-12 | DriftVaccinationRepository, StatusPanel y proveedores de lectura | Fallos parciales y totales con reintento. |
| RF-13 | Resultados tipados y controladores de escritura | Reversión, borrador y nueva confirmación de eliminación. |
| RF-14 | VaccinationDraft y detalle | Notas opcionales, límite y retirada. |
| RF-15 | VaccinationRules y diálogos | Coincidencias, exclusión propia y revisión. |
| RF-16 | VaccinationRules y vaccination_completions | Selección manual, omisión, continuidad y atomicidad. |
| RF-17 | upcomingDosesProvider y UpcomingDosesSection | Previsiones sin completar, fechas pasadas y desempate. |
| RF-18 | HomeScreen y VaccinationIdentity | Acciones separadas y ordinales visibles y anunciados. |
| RNF-01 | AppDatabase y DatabaseSession | Actualización, reapertura en modo avión y fechas civiles. |
| RNF-02 | Controladores y StatusPanel | Esperas anunciadas y una operación por intento. |
| RNF-03 | Semantics, SectionLayout y DesignTokens | TalkBack, texto máximo y 48 × 48 dp. |
| RNF-04 | AppLocalizations y KoraTheme | Español, contraste y ambos temas. |
| RNF-05 | Claves compuestas, transacciones y lectura por mascota | Aislamiento y reversión completa tras fallo. |
| RNF-06 | Código compartido y protocolo de aceptación | Solo Android durante el desarrollo. |

**Cobertura del diseño:** 18 de 18 RF y 6 de 6 RNF. La ejecución de las pruebas de SPEC-003 corresponde a la fase de implementación.

## 8. Riesgos y decisiones de diseño

- **Compatibilidad de datos.** La validación estricta del DDL puede rechazar una base equivalente creada de otra forma. Contrastar la base v2 instalada desde cero con una actualizada desde v1 antes de fijar las definiciones aceptadas. Conservar siempre el archivo desconocido.
- **Coste de lectura.** Una suscripción por mascota evita cargar todos los historiales en Inicio. Calcular ordinales y previsiones en memoria requiere leer el historial completo de la mascota abierta. Medir con historiales extensos antes de plantear paginación, que afectaría a los ordinales y a la detección de coincidencias.
- **Integridad durante confirmaciones.** Separar previsión y cumplimiento añade una tabla y obliga a revisar ambos extremos al editar. La revalidación transaccional evita confirmar sobre datos obsoletos. Con información ilegible, la detección de duplicados y previsiones se limita a entradas verificables.
