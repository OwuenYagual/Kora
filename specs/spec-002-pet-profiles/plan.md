# SPEC-002 · Plan técnico de perfiles de mascotas

**Estado:** APPROVED

El perfil se confirma en una sola escritura local que incluye sus datos y su foto. Inicio y la ficha observan esa misma información. Si una ficha resulta ilegible, Inicio mantiene el acceso a las demás y permite reintentar.

**Base de diseño.** Dart/Flutter compatible con Android e iOS, sobre `feat/spec-001-app-foundation-theme` en `9cd242200d3b40c3b5801656099a9d22e6eede24`. Esa revisión contiene la aplicación, el manifiesto de dependencias y las pruebas de SPEC-001. La rama documental de SPEC-002 aún carece de esa base Flutter. La referencia funcional son los 12 RF, los cuatro RNF y las siete clarificaciones de la [especificación aprobada](spec.md).

## 1. Constitution Check

| Artículo | Aplicación en SPEC-002 |
|---|---|
| 1 · Stack | Flutter, Riverpod y Drift con las dependencias directas de SPEC-001. Los SDK de Android e iOS (este último para Release v1.0) proporcionan cámara y selector. |
| 2 · Especificación | El diseño se somete a revisión. Para implementar cada cambio se requerirá una tarea pendiente que lo cubra sobre la base Flutter de referencia. |
| 3 · Capas | El dominio valida la ficha, el repositorio traduce filas y confirma escrituras, Riverpod publica estados y los widgets presentan resultados y emiten acciones. |
| 4 · Persistencia | Alta, consulta, edición y foto funcionan en modo avión. El commit de SQLite confirma el resultado al usuario. Las cuentas y la sincronización remota pertenecen a entregas posteriores. |
| 5 · Pruebas | Cada regla de dominio tiene una prueba. Las consultas y escrituras se ejecutan contra SQLite real. La migración y la reapertura se verifican en disco. |
| 6 y 7 · Recordatorios y pautas médicas | El perfil identifica una mascota. Los recordatorios, tratamientos y cálculos clínicos quedan fuera del módulo. |
| 8 · Idioma | Identificadores, SQL, pruebas y commits en inglés. Textos y semántica de Kora en español desde el catálogo existente. El motivo de acceso a la cámara que presentará iOS en v1.0 también se declara en español. |
| 9 · Plataformas | Solo Android para compilación, ejecución y QA móvil durante el desarrollo. Mantener el contrato Dart compartido y diferir la integración nativa y validación de iOS a la estabilización previa a Release v1.0. |

## 2. Arquitectura y archivos

Las rutas de cada celda se resuelven respecto del directorio de su fila. `core/storage` mantiene una conexión por sesión. `features/pets` posee los perfiles y sus reglas. Inicio consume el mismo repositorio que la ficha.

| Directorio | Archivos y cambio previsto |
|---|---|
| `lib/core/storage/` | Añadir `pet_tables.drift`. Modificar `foundation_tables.drift` y `app_database.dart`. Regenerar `app_database.g.dart`. Reutilizar la apertura privada de `database_connection.dart`. |
| `lib/features/pets/domain/` | Añadir `pet_profile.dart` para perfil y resumen, `pet_draft.dart` para validación y edición, `pet_repository.dart` para contratos y resultados, y `pet_photo_source.dart` para la obtención de una imagen. |
| `lib/features/pets/data/` | Añadir `drift_pet_repository.dart` para consulta y escritura y `platform_pet_photo_source.dart` para el canal de cámara y galería. |
| `lib/features/pets/presentation/` | Añadir `pet_detail_screen.dart` con la consulta por identificador, `pet_form_screen.dart` y `pet_form_controller.dart` para alta y edición. |
| `lib/features/home/` | Adaptar `presentation/home_controller.dart` y `presentation/home_screen.dart`. Retirar `domain/home_repository.dart`, `domain/pet_registry_status.dart` y `data/drift_home_repository.dart` cuando sus consumidores observen perfiles reales. |
| `lib/app/` | Adaptar `app_providers.dart` y `navigation_shell.dart`. Conservar el arranque de `kora_app.dart`, el acceso a Ajustes y el navegador raíz. |
| `lib/l10n/` | Ampliar `app_es.arb` y regenerar `app_localizations.dart` y `app_localizations_es.dart` con `flutter gen-l10n`. |
| `android/app/src/main/` | Modificar `kotlin/com/example/kora/MainActivity.kt` y `AndroidManifest.xml`. Añadir `res/xml/pet_photo_paths.xml` para el temporal privado de captura. |
| `ios/Runner/` · **Diferido a Release v1.0 (T07)** | Modificar `AppDelegate.swift` para registrar y atender el canal en el motor implícito existente, e `Info.plist` para describir el uso de la cámara. |

## 3. Persistencia y migración

### Esquema v2

`AppDatabase` incluye los dos archivos Drift. La tabla nueva `pets` contiene una fila por mascota. `storage_probe` y `appearance_preference` mantienen las definiciones de v1. Los campos opcionales tienen valor predeterminado `NULL`. El nombre y la especie se proporcionan en cada alta.

| Columna | Tipo y restricciones |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT`. Identidad estable y orden de registro entre homónimos, independiente del reloj del dispositivo. |
| `name` | `TEXT NOT NULL CHECK (length(trim(name)) > 0)`. El repositorio guarda el texto validado con su escritura original. |
| `species` | `TEXT NOT NULL CHECK (species IN ('dog','cat','other'))`. |
| `other_species` | `TEXT` opcional. Una restricción de tabla exige `other_species IS NOT NULL AND length(trim(other_species)) > 0` para `other`, y `other_species IS NULL` para los otros valores. |
| `breed` | `TEXT` opcional. Una raza vacía tras quitar espacios exteriores se guarda como `NULL`. |
| `sex` | `TEXT CHECK (sex IS NULL OR sex IN ('male','female'))`. «Sin especificar» corresponde a `NULL`. |
| `birth_date` | `TEXT` opcional con forma de fecha civil `YYYY-MM-DD` verificada en la restricción de columna. El dominio verifica el calendario y el día local antes de escribir. |
| `photo_jpeg`, `thumbnail_jpeg` | `BLOB` opcionales. Una restricción de tabla admite ambos `NULL` o dos BLOB no vacíos. La foto y su miniatura pertenecen a la misma versión del perfil. |

El único índice de acceso necesario es la clave primaria. La lista completa se ordena después de validar sus filas. Se admiten coincidencias de nombre y especie. No hay claves foráneas porque los perfiles constituyen la única entidad nueva y la foto forma parte de su fila.

### Apertura y estrategia de migración

1. Elevar `schemaVersion` de 1 a 2. Para una instalación nueva, `onCreate` ejecuta en una transacción `createAll()`, la semilla v2 de `storage_probe` con `(1, 0)` mediante la directiva Drift existente y `PRAGMA user_version = 2`. La lista y la tabla de apariencia empiezan vacías. Eliminar la definición y la semilla de `initial_registry_state` del esquema de creación.
2. Para `onUpgrade(from: 1, to: 2)`, abrir una transacción. Comprobar la presencia y estructura de las tres tablas v1 mediante los metadatos SQLite, la fila válida de sondeo y el marcador único `(1, 'empty')`. Admitir tanto ausencia de preferencia como una elección con valor desconocido. La lectura de apariencia conserva su política de recuperación de SPEC-001.
3. Dentro de esa transacción crear únicamente `pets`, eliminar `initial_registry_state` y fijar `PRAGMA user_version = 2`. No ejecutar `createAll()` sobre una instalación v1. Preservar la fila de sondeo y, si existe, cada valor de `appearance_preference`, incluido `updated_at_utc_ms`.
4. Si fallan la validación, la creación o el commit, revertir la transacción completa y propagar el error al mecanismo de arranque de SPEC-001. Conservar el archivo. Rechazar transiciones desconocidas y mantener la protección existente de `DatabaseSession` frente a bases previas sin versión. Un reintento satisfactorio debe llevar al mismo esquema que una instalación nueva.

### Contrato del repositorio

| Operación de `PetRepository` | Resultado y garantías |
|---|---|
| `watchList()` | Flujo de resúmenes y número de entradas ilegibles. Proyectar solo los campos necesarios para validar la identidad, ordenar, agrupar y mostrar cada entrada, incluida su miniatura. Mapear las filas individualmente. Un fallo de ejecución de la consulta produce error general. La ausencia confirmada de filas produce vacío. |
| `watchById(id)` | Flujo con resultado distinguible para perfil legible, ausente o ilegible. Cargar la foto completa al consultar el detalle. Un registro ilegible conserva los bytes y valores almacenados para un reintento. |
| `create(draft)` | Validar y escribir campos, foto y miniatura en una transacción. Devolver el identificador únicamente después de confirmar el commit. |
| `update(id, draft)` | Aplicar los campos y la intención de conservar, reemplazar o quitar foto en una transacción. Exigir exactamente una fila actualizada. La ausencia del identificador produce fallo y conserva el borrador. |

Ordenar con una clave de comparación española compartida por la lista y la agrupación. Ignorar mayúsculas y comparar vocales acentuadas en el grupo de su vocal, con `ñ` entre `n` y `o`. Tratar las secuencias compuestas y descompuestas de esas letras de igual forma. Desempatar nombres equivalentes por `id` ascendente. Calcular el ordinal dentro del grupo de nombre y especie visible equivalentes. Recalcularlo tras un alta o un cambio de nombre o especie. El nombre almacenado conserva su ortografía. La ordenación no depende de la intercalación `NOCASE` de SQLite.

## 4. Dominio, estado y fotografía

**Validación.** `PetProfile` representa la versión confirmada. `PetDraft` conserva los valores iniciales, los editados y la intención sobre la foto. Validar nombre, especie libre y raza tras quitar espacios exteriores, con un máximo de 80 grafemas por campo. Inyectar desde la composición la función de conteo basada en `String.characters` que proporciona Flutter para mantener el dominio en Dart puro. Conservar la entrada completa ante error. Para «Otra», exigir la especie escrita. Para «Perro» o «Gato», guardar el campo de especie libre como ausente. Validar la fecha por componentes para detectar días inexistentes, comparándola con el día civil local suministrado a la operación.

**Riverpod.** `petRepositoryProvider` obtiene `databaseSessionProvider.open` y `petPhotoSourceProvider` suministra el adaptador de plataforma. `homeControllerProvider` observa una única suscripción a la lista. Distingue carga, vacío confirmado, datos, resultado parcial y error general. `petDetailProvider(id)` observa la ficha por identidad. Al reintentar una consulta se reemplaza la suscripción afectada y se descartan emisiones antiguas. El reintento deja accesibles el resto de las secciones.

**Formulario.** Una instancia de `PetFormController` por ruta recibe el perfil inicial o un borrador vacío. El estado conserva valores, cambios pendientes, errores por campo y la operación en curso. Las emisiones de la ficha no reinicializan un borrador modificado. Una segunda pulsación durante una selección de foto o una escritura se ignora. Una cancelación del selector conserva la foto anterior. Durante el guardado se bloquean la edición y la salida, incluido el gesto de volver. Tras el commit se navega una sola vez. Si falla, vuelven a habilitarse los controles y «Reintentar» envía la edición conservada. Una excepción de plataforma o SQLite se convierte en un resultado de dominio y la interfaz lo traduce a español.

**Contrato de imagen.** Canal `kora/pet_photo`, métodos `capture` y `pick`. Éxito devuelve `photoJpeg` y `thumbnailJpeg` como bytes, cancelación devuelve `null` y los errores usan códigos `permissionDenied`, `unavailable` o `unreadable`. Corregir la orientación, conservar las proporciones y generar JPEG de hasta 1600 píxeles de lado mayor y miniatura de hasta 160, sin ampliar. Decodificar a escala fuera del hilo de interfaz. Un archivo ilegible, una selección disponible solo en la nube que falle en modo avión o una denegación deja intacto el borrador. Hasta el commit, el archivo temporal y la vista previa no sustituyen la foto confirmada.

- **Android.** Solicitar una imagen mediante el selector del sistema (`ACTION_OPEN_DOCUMENT`, `CATEGORY_OPENABLE`, `image/*`). Delegar la captura con `ACTION_IMAGE_CAPTURE` y `EXTRA_OUTPUT` a una URI temporal privada de `FileProvider`, con concesión temporal de lectura y escritura. El proveedor no se exporta y limita el acceso al subdirectorio de capturas. Leer el resultado elegido por el usuario con el permiso de la URI. Gestionar cancelación, ausencia de cámara y pérdida del resultado si se destruye el proceso. Liberar los temporales al terminar y depurar los abandonados al siguiente arranque. [Captura de imágenes en Android](https://developer.android.com/reference/android/provider/MediaStore)
- **iOS · Pendiente para Release v1.0 (T07).** Registrar el canal en `didInitializeImplicitFlutterEngine`. Presentar `PHPickerViewController` para una imagen y `UIImagePickerController` con cámara para captura desde la escena activa. Para el acceso a la cámara, declarar `NSCameraUsageDescription` con el texto «Kora usa la cámara para tomar la foto de tu mascota». El selector concede acceso a la imagen elegida sin permiso general de fototeca. Normalizar los bytes antes de devolverlos a Flutter. [Selector de fotos de Apple](https://developer.apple.com/documentation/PhotoKit/selecting-photos-and-videos-in-ios) · [Acceso a la cámara](https://developer.apple.com/documentation/avfoundation/requesting-authorization-to-capture-and-save-media)

## 5. Navegación e interfaz

Usar el `Navigator` existente y rutas Material con argumentos tipados. Inicio y Ajustes permanecen en `NavigationShell`. Las rutas de perfiles se apilan sobre el shell y ocupan la pantalla completa. El detalle observa por identificador al volver de la edición.

| Entrada | Ruta y jerarquía | Resultado observable |
|---|---|---|
| Inicio sin registros o con una lista | `NavigationShell → SectionLayout → HomeScreen` | Espera con «Consultando las mascotas». Vacío confirmado con el mensaje existente y «Registrar mascota». Con datos, cada fila abre su ficha. Un fallo parcial conserva las filas legibles junto al aviso y «Reintentar». Ajustes sigue accesible desde la barra. |
| «Registrar mascota» | `/pets/new → PetFormScreen` | Alta vacía. Guardar con éxito vuelve a Inicio y el flujo local incorpora la nueva entrada. |
| Entrada de mascota | `/pets/:id → PetDetailScreen` | Muestra los datos confirmados y ofrece «Editar mascota». Ante un fallo permite reintentar o volver a Inicio. |
| «Editar mascota» | `/pets/:id/edit → PetFormScreen` | Precarga los valores confirmados. Guardar con éxito o confirmar el descarte devuelve a la ficha. |

El formulario usa `SectionLayout`, campos etiquetados en español y una única acción «Guardar». El selector de imagen ofrece «Tomar foto» y «Elegir del dispositivo». Una foto presente admite reemplazo o «Quitar foto». El botón y el gesto de volver pasan por la misma protección de salida con `PopScope`. Un formulario modificado ofrece «Seguir editando» y «Descartar cambios». Durante una escritura permanece visible «Guardando…». Un fallo anuncia «No se guardó la ficha» y ofrece «Reintentar». Un fallo parcial de lista identifica la cantidad afectada con pluralización española y nunca presenta el mensaje de cero mascotas.

Aplicar `KoraTheme`, los roles de color Material y `DesignTokens` existentes. Mantener Roboto local, títulos de sección 28/36, subtítulos 20/28, cuerpo y acciones 16/24, margen horizontal de 20, espaciados de 4 a 32 y controles de al menos 48 × 48 unidades lógicas. Usar `StatusPanel` para espera y recuperación. Cada fila expone nombre, especie y ordinal en una sola etiqueta accionable. El error se asocia con su campo y cada transición de guardado se anuncia una sola vez. El desplazamiento permite alcanzar todos los controles con texto máximo. La composición conserva el borrador al cambiar de tema o volver de la cámara con el proceso activo. Criterios de diseño contrastados con la guía instalada en `.agents/skills/frontend-design/SKILL.md`.

## 6. Dependencias, pruebas y trazabilidad

**Dependencias.** Reutilizar las dependencias directas de la base de referencia: Flutter, `flutter_riverpod`, `drift`, `path_provider`, `material_ui`, `intl`, `flutter_localizations`, `flutter_test`, `drift_dev` y `build_runner`. El diseño no requiere añadir paquetes a `pubspec.yaml`. Los únicos cambios de configuración móvil previstos se describen en las secciones 2 y 4. Se conserva la generación Drift y de localizaciones. Los providers siguen el patrón manual de SPEC-001.

### Estrategia de pruebas

Cada fila identifica los archivos futuros relativos al directorio indicado. Escribir primero las pruebas de comportamiento. Usar SQLite real para migraciones, repositorios y fallos de escritura. Se pueden controlar los tiempos de emisión y simular respuestas del canal fotográfico.

| Directorio | Archivos y comprobaciones |
|---|---|
| `test/features/pets/` · dominio | `pet_draft_test.dart`. Alta mínima, espacios, 80 y 81 grafemas, emoji compuesto, especie «Otra», opcionales vacíos, fecha bisiesta, fecha imposible, día futuro y cambio de día local. |
| `test/core/storage/` | Añadir `schema_v2_test.dart`, `migration_v1_to_v2_test.dart` y `fixtures/schema_v1.sql` con el esquema y las semillas reales de v1 independientes del generador actual. Trasladar las verificaciones de instalación de `schema_v1_test.dart` al esquema v2. Adaptar `database_reopen_test.dart` y representar ahora la versión futura con v3. |
| `test/features/pets/` · repositorio | `drift_pet_repository_test.dart`. Usar `NativeDatabase.memory()` para restricciones, alta, edición, identidad, orden español, ordinales y renombrado. Verificar orden con «Nina», «Niña» y vocales acentuadas. Introducir una fila ilegible para verificar recuperación parcial y un fallo de consulta para verificar el error general. Provocar una escritura rechazada en SQLite y comprobar que campos, foto y miniatura conservan su versión. |
| `test/features/pets/` · estado y plataforma | `pet_form_controller_test.dart`, `platform_pet_photo_source_test.dart`. Cubrir selección, cancelación, permiso denegado, resultado ilegible, doble pulsación y reintento. Verificar que el borrador sobrevive a un fallo y que el nombre de canal, métodos, bytes y errores coinciden con el contrato. |
| `test/features/pets/` · widgets | `pet_form_screen_test.dart`, `pet_detail_screen_test.dart`. Comprobar alta y edición, estados de carga y fallo, descarte, espera ante el gesto de volver y navegación al destino correcto tras el commit. |
| `test/features/home/` | Adaptar `home_screen_test.dart` al CTA y a la lista reales. Sustituir `home_repository_test.dart` por los casos equivalentes del repositorio de perfiles. Verificar estado vacío frente a única ficha ilegible y el ordinal accesible de cada homónimo. |
| `test/app/`, `test/shared/` | Adaptar `test/app/navigation_test.dart`, `test/app/locale_and_lifecycle_test.dart`, `test/app/accessibility_journey_test.dart` y `test/shared/accessibility_test.dart`. Recorrer las rutas con claro y oscuro, entorno en inglés, semántica española y texto máximo. |
| `test/features/appearance/`, `test/features/startup/` | Adaptar `test/features/appearance/settings_screen_test.dart`, `test/features/startup/startup_gate_test.dart` y `test/features/startup/storage_access_test.dart` para usar la barra de Ajustes y los perfiles reales. Mantener la cobertura de fallos de acceso y recuperación de apariencia. |

**Prueba de actualización en disco.** Crear un archivo temporal v1 a partir del SQL congelado, fijar `user_version = 1`, establecer un bit de sondeo válido y una preferencia con fecha conocida, cerrar y migrar con la conexión real. Verificar valores exactos, desaparición del marcador, cero perfiles y versión 2 tras cerrar y reabrir. Repetir con preferencia ausente y desconocida. Para comprobar la reversión, configurar el archivo de prueba con `journal_mode=DELETE` y `busy_timeout=0`. Mantener una transacción de lectura activa en una segunda conexión mientras la primera migra. El lector permite la escritura inicial, pero impide que el migrador adquiera el bloqueo exclusivo para confirmar. Tras el fallo, liberar el lector y cerrar la conexión de migración. Reabrir independientemente y comprobar que siguen presentes el marcador, la versión 1 y los datos originales. Conservar además una prueba de marcador v1 inválido y de versión futura rechazada.

**Cierre en Android (T12) y host.** Probar cámara y selector reales en Android, cancelación, denegación, borrado del original y reapertura en modo avión. Verificar TalkBack con texto máximo. Ejecutar generación Drift cuando corresponda, regeneración de localizaciones al modificar el catálogo, formato, análisis con `--fatal-infos` y `flutter test --no-pub` sobre la implementación.

### Trazabilidad técnica

| RF/RNF | Componente responsable | Verificación observable |
|---|---|---|
| RF-01 | `HomeScreen`, flujo de lista y ruta de alta | Solo cero confirmado presenta el estado vacío con «Registrar mascota». |
| RF-02 | `PetDraft`, formulario y repositorio | Se rechazan los campos obligatorios vacíos y los textos de 81 grafemas sin truncar la entrada. |
| RF-03 | `PetDraft` y campos opcionales | Se guarda un perfil mínimo y se señalan raza excesiva o fecha inválida. |
| RF-04 | `PetPhotoSource`, canal y formulario | Cámara y selector ofrecen vista previa. La foto confirmada sobrevive al borrado del original. |
| RF-05 | Intención fotográfica del borrador y transacción de edición | Reemplazar o quitar solo afecta a la ficha tras confirmar. |
| RF-06 | `PetFormController`, `create` y retorno a Inicio | Dos pulsaciones producen una entrada y una sola navegación. |
| RF-07 | `watchList`, ordenación y filas de Inicio | Nombre, especie, miniatura opcional y ordinal se actualizan después del commit. |
| RF-08 | `watchById` y detalle | Abrir un identificador muestra sus datos confirmados y ofrece editar. |
| RF-09 | `update`, detalle y observadores de lista | La edición se refleja en ambos destinos y conserva las demás fichas. |
| RF-10 | Borrador inicial y `PopScope` | Botón y gesto permiten continuar o descartar y respetan el destino de retorno. |
| RF-11 | Transacción, controlador y acción de reintento | Un fallo conserva borrador y foto y permite reintentar sin duplicar el alta. |
| RF-12 | Resultados de consulta y `StatusPanel` | El fallo parcial mantiene las filas legibles. El fallo total ofrece recuperación. |
| RNF-01 | Base privada, transacción y foto propia | Al reabrir sin red se recupera la última ficha confirmada con su foto. |
| RNF-02 | Estados pendientes y escritura única | El formulario permanece visible durante el guardado y comunica su resultado. |
| RNF-03 | Semántica, ordinales y tokens táctiles | Lector de pantalla y texto máximo permiten completar el recorrido. |
| RNF-04 | Catálogo español y tema de SPEC-001 | La apariencia elegida y los textos en español se mantienen con el dispositivo en otro idioma. |

**Riesgos para la revisión.** Las fotos aumentan el tamaño de la base. La miniatura y la proyección de lista evitan cargar imágenes completas en Inicio. En la estabilización previa a Release v1.0, compilar el adaptador iOS con Xcode (T07) y repetir el recorrido de T12 en un iPhone con cámara, selector y VoiceOver (T13). Antes de iniciar tareas de implementación deberá estar disponible la revisión Flutter de referencia en la rama de trabajo.
