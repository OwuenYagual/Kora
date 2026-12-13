# SPEC-001 · Plan técnico de inicio, navegación y apariencia de Kora

**Estado:** APPROVED

La decisión central es comprobar por separado el acceso general al almacenamiento, la lectura de la preferencia de apariencia y la consulta de Inicio. Cada operación tiene una consecuencia distinta para la persona: bloquear la entrada, entrar con «Sistema» o mantener Ajustes disponible mientras Inicio ofrece reintentar. [RF-01] [RF-06] [RF-09] [RF-11]

**Plataformas:** Código compartido compatible con Android e iOS. Las referencias locales son [AGENTS.md](../../AGENTS.md), la [constitución](../../docs/constitution.md), la [especificación aprobada](spec.md) y la [guía de diseño instalada](../../.agents/skills/frontend-design/SKILL.md).

## 1. Constitution Check

| Artículo | Verificación del diseño | Trazabilidad |
|---|---|---|
| 1. Stack | Flutter con Dart 3.x, Riverpod y Drift sobre SQLite. Material 3 resuelve la presentación. La sección 6 identifica las dependencias propuestas. El repositorio aún carece de `pubspec.yaml`; cualquier paquete adicional requiere aprobación explícita también en la especificación antes de incorporarlo. | [RF-01] [RF-03] [RF-05] [RF-06] |
| 2. Especificación | SPEC-001 está aprobada. La implementación en `lib/` requiere además una tarea pendiente que cubra el cambio en `tasks.md`. | [RF-01] a [RF-11] |
| 3. Lógica e interfaz | Los widgets observan estados Riverpod y emiten acciones. El dominio define resultados y reglas; los repositorios ejecutan las operaciones de almacenamiento. Un widget nunca abre la base, interpreta excepciones SQLite ni decide si hay cero mascotas. | [RF-02] [RF-05] [RF-06] [RF-09] [RF-10] [RF-11] |
| 4. Persistencia | La preferencia se confirma tras un commit local. La comprobación de acceso y la consulta de Inicio funcionan en modo avión. Las tablas de esta entrega contienen exclusivamente metadatos del dispositivo; el alcance aprobado excluye registros sanitarios y sincronización. | [RF-01] [RF-02] [RF-05] [RF-07] [RF-09] [RF-11] |
| 5. Pruebas | Cada transición de dominio tiene una comprobación observable. Los repositorios se prueban con SQLite real mediante `NativeDatabase.memory()`. La reapertura del archivo se prueba además en disco temporal. La suite completa debe pasar antes de cerrar una tarea. | [RF-01] a [RF-11] |
| 6. Recordatorios | Fuera del alcance de SPEC-001. Los avisos de espera y error son mensajes de la pantalla, sin programación de notificaciones ni solicitud de permisos. | [RF-06] [RF-07] [RF-10] [RF-11] |
| 7. Pautas médicas | Fuera del alcance de SPEC-001. El estado de Inicio solo informa sobre la disponibilidad del registro; no contiene datos clínicos ni calcula tratamientos o dosis. | [RF-02] [RF-11] |
| 8. Idioma | Identificadores, esquema, pruebas y commits en inglés. Mensajes, controles y etiquetas accesibles en español desde `lib/l10n/`, incluidos los que aparecen antes de abrir la base. | [RF-01] a [RF-11] |
| 9. Validación Android-First | Durante el desarrollo, compilar, ejecutar y validar la app únicamente en Android. Conservar `ios/` y mantener el código compartido independiente de la plataforma. | [RF-01] a [RF-11] |

## 2. Estructura de módulos y carpetas

La organización es Feature-First. `core/` posee la conexión y el esquema compartidos. Cada funcionalidad posee sus reglas, sus consultas y su presentación. El punto de composición enlaza contratos con implementaciones. Las etiquetas de cada directorio se aplican a los archivos enumerados en él.

```text
lib/
├── main.dart                              [RF-01, RF-08]
├── app/
│   ├── kora_app.dart                      [RF-01, RF-04, RF-08]
│   ├── app_providers.dart                 [RF-01, RF-05, RF-06, RF-11]
│   └── navigation_shell.dart              [RF-02, RF-03, RF-04]
├── core/
│   └── storage/
│       ├── app_database.dart              [RF-01, RF-05, RF-06, RF-11]
│       ├── database_connection.dart       [RF-01, RF-06, RF-07]
│       └── foundation_tables.drift        [RF-02, RF-05, RF-07, RF-09, RF-11]
├── l10n/
│   └── app_es.arb                         [RF-01 a RF-11]
├── shared/
│   ├── theme/
│   │   ├── kora_theme.dart                [RF-03, RF-04, RF-08]
│   │   └── design_tokens.dart             [RF-02, RF-03, RF-05, RF-06]
│   └── widgets/
│       ├── section_layout.dart            [RF-02, RF-03, RF-05]
│       └── status_panel.dart              [RF-02, RF-06, RF-07, RF-10, RF-11]
└── features/
    ├── startup/
    │   ├── domain/       startup_state.dart, storage_access.dart            [RF-01, RF-06, RF-07]
    │   ├── data/         drift_storage_access.dart                          [RF-01, RF-06, RF-07]
    │   └── presentation/ startup_controller.dart, startup_gate.dart         [RF-01, RF-06, RF-07, RF-08]
    ├── appearance/
    │   ├── domain/       appearance_choice.dart, appearance_repository.dart [RF-04, RF-05, RF-09, RF-10]
    │   ├── data/         drift_appearance_repository.dart                   [RF-05, RF-09, RF-10]
    │   └── presentation/ appearance_controller.dart, settings_screen.dart  [RF-04, RF-05, RF-09, RF-10]
    └── home/
        ├── domain/       pet_registry_status.dart, home_repository.dart     [RF-02, RF-11]
        ├── data/         drift_home_repository.dart                         [RF-02, RF-11]
        └── presentation/ home_controller.dart, home_screen.dart             [RF-02, RF-03, RF-11]

test/
├── core/storage/          schema_v1_test.dart, database_reopen_test.dart     [RF-01, RF-05, RF-07, RF-09]
├── features/startup/      storage_access_test.dart, startup_controller_test.dart,
│                          startup_gate_test.dart                             [RF-01, RF-06, RF-07, RF-08]
├── features/appearance/   appearance_repository_test.dart, appearance_controller_test.dart,
│                          settings_screen_test.dart                          [RF-04, RF-05, RF-09, RF-10]
├── features/home/         home_repository_test.dart, home_screen_test.dart   [RF-02, RF-11]
├── app/                   navigation_test.dart, locale_and_lifecycle_test.dart [RF-02, RF-03, RF-04, RF-08]
└── shared/                theme_tokens_test.dart, accessibility_test.dart    [RF-02 a RF-11]
```

`domain/` utiliza tipos de Dart y desconoce Flutter, Riverpod y Drift. `data/` implementa los contratos de su propia funcionalidad. `presentation/` consume esos contratos mediante providers. `shared/` recibe contenido localizado y acciones por parámetro; tampoco conoce repositorios. [RF-01] a [RF-11]

## 3. Persistencia local inicial · Drift y SQLite

**Archivo y ciclo de vida.** Una base `kora.sqlite` en el directorio privado de soporte de la aplicación. El primer fotograma puede mostrar la espera antes de acceder al disco. Drift abre la conexión en segundo plano; el ámbito raíz de Riverpod conserva la conexión aceptada durante la sesión. No hacen falta cuenta, red ni permisos de almacenamiento compartido. [RF-01] [RF-06] [RF-07] [Documentación de Drift nativo](https://drift.simonbinder.eu/platforms/vm/) · [Directorios de soporte](https://pub.dev/packages/path_provider)

**Esquema inicial v1.** Inicio consulta un estado inicial local. La creación del esquema y de sus filas iniciales ocurre en una sola transacción.

| Tabla | Columnas y restricciones | Dato inicial y uso |
|---|---|---|
| `storage_probe` | `id INTEGER PRIMARY KEY CHECK (id = 1)`, `probe_bit INTEGER NOT NULL CHECK (probe_bit IN (0,1))` | Una fila con valor 0. Permite comprobar lectura y escritura real sin tocar las preferencias. [RF-01] [RF-06] [RF-07] |
| `appearance_preference` | `id INTEGER PRIMARY KEY CHECK (id = 1)`, `mode TEXT NOT NULL`, `updated_at_utc_ms INTEGER NOT NULL` | Sin fila al instalar. Ausencia significa «nunca eligió». Las escrituras admiten `system`, `light` y `dark`; un valor existente desconocido se conserva y activa RF-09. [RF-04] [RF-05] [RF-09] [RF-10] |
| `initial_registry_state` | `id INTEGER PRIMARY KEY CHECK (id = 1)`, `state TEXT NOT NULL CHECK (state = 'empty')` | Una fila `empty`, creada únicamente al inicializar una instalación nueva. Una fila ausente, inválida o ilegible produce un fallo de consulta. [RF-02] [RF-11] |

**Comprobación de acceso.** Leer la fila de `storage_probe`; después invertir `probe_bit` en una transacción, verificar que se actualizó exactamente una fila y esperar la confirmación del commit. Una consulta satisfactoria por sí sola no habilita Inicio. Una transacción revertida por diseño tampoco demostraría que se puede confirmar una escritura. Si la lectura funciona y falla la escritura o su confirmación, se emite `writeUnavailable`. Si no se puede abrir o leer, se emite `readUnavailable`. En la primera creación, un fallo de disco lleno o solo lectura al crear el esquema se clasifica como fallo de escritura cuando la causa es identificable. [RF-01] [RF-06] [RF-07]

**Preferencias y fechas.** Guardar la elección y su fecha en una sola operación atómica. `updated_at_utc_ms` representa milisegundos desde el Unix epoch en UTC. Un arranque, un cambio de zona horaria o la aplicación provisional de «Sistema» no actualizan esa fecha. El plazo de diez segundos se mide con tiempo monotónico, independiente del reloj civil. [RF-04] [RF-05] [RF-06] [RF-09] [RF-10]

**Recuperación y evolución.** Un intento fallido conserva el archivo; «Reintentar» abre o reutiliza un recurso válido tras liberar el intento anterior. Una base existente con un esquema desconocido o inconsistente nunca se trata como instalación nueva. Una preferencia ilegible queda aislada cuando el acceso general está confirmado. Una consulta de Inicio fallida afecta únicamente a Inicio. La futura especificación de perfiles sustituirá el estado `empty` mediante una migración versionada antes de permitir registrar la primera mascota. [RF-02] [RF-06] [RF-07] [RF-09] [RF-11]

## 4. Flujos clave y gestión de estado · Riverpod

### Arranque y dependencias [RF-01] [RF-04] [RF-06] [RF-07] [RF-08] [RF-09]

`main` monta inmediatamente `ProviderScope` y la aplicación en español. La pantalla de espera depende solo del SDK, los recursos locales de idioma y el tema del dispositivo. El coordinador conserva un identificador por intento y un único propietario de la apertura en disco.

```text
start or retry:
  if an attempt is active: return
  begin a new attempt with a monotonic deadline of 10 seconds
  publish Checking; use system appearance

  open storage and verify committed read/write access
  if access fails: publish ReadUnavailable or WriteUnavailable
  if the deadline expires first: publish TimedOut

  if access succeeds:
    read the appearance preference
    missing    → System
    valid      → stored choice
    unreadable → System + warning in Settings
    publish Ready with the initial appearance and open Home
```

El plazo cubre la comprobación de acceso. Si el acceso ya se confirmó y solo queda pendiente la preferencia al alcanzarse el plazo, la aplicación entra con «Sistema» y aviso en Ajustes. Un fallo general de almacenamiento confirmado durante esa lectura sigue la vía de fallo general. El coordinador invalida resultados tardíos antes de que puedan abrir Inicio, cambiar el tema o cerrar una conexión adoptada por otro intento. Los reintentos no lanzan aperturas concurrentes sobre el mismo archivo; si aún se está liberando el recurso anterior, esa espera cuenta dentro del nuevo plazo. El controlador gestiona los reintentos explícitos de la persona. [RF-06] [RF-07] [RF-08] [RF-09]

### Apariencia y guardado [RF-04] [RF-05] [RF-08] [RF-09] [RF-10]

El estado distingue la elección efectiva, la elección pendiente, el resultado de guardado y un posible aviso de lectura. `MaterialApp` recibe el modo efectivo. Cuando este es «Sistema», la luminosidad vigente se obtiene del dispositivo, también al volver del segundo plano. La sección activa pertenece a otro provider y sobrevive al cambio de tema.

```text
select(choice):
  retain the current effective choice
  publish Saving(choice); announce saving; disable duplicate submissions
  await repository.save(choice)
  on commit: publish Saved(choice); clear any previous read warning
  on failure: retain the effective choice; publish SaveFailed(choice)

retry save:
  submit the retained pending choice once
```

Si la preferencia anterior es ilegible, «Sistema» es un valor provisional. La persona puede elegir explícitamente «Sistema», aunque ya se vea aplicado. Solo la confirmación de esa escritura reemplaza el valor ilegible y retira el aviso. [RF-05] [RF-09] [RF-10]

### Inicio y navegación [RF-02] [RF-03] [RF-11]

Una vez en `Ready`, el controlador de Inicio emite `Loading`, `ConfirmedEmpty` o `QueryFailed`. Solo `ConfirmedEmpty` habilita el mensaje de cero mascotas. «Reintentar» en Inicio vuelve a consultar `initial_registry_state`; la barra inferior y Ajustes siguen disponibles. «Abrir Ajustes» usa la misma acción de navegación que el destino inferior «Ajustes». [RF-02] [RF-03] [RF-11]

## 5. Contratos de navegación, localización y sistema de diseño

### Navegación [RF-01] [RF-02] [RF-03] [RF-04] [RF-06] [RF-07] [RF-11]

| Destino lógico | Contrato |
|---|---|
| `/` · Acceso | Contiene espera y fallo crítico. Oculta la navegación principal. Una vez confirmado el acceso, presenta `/inicio`. [RF-01] [RF-06] [RF-07] |
| `/inicio` · Inicio | Sección inicial de cada apertura en frío. Distingue carga, vacío confirmado y fallo de consulta. «Abrir Ajustes» selecciona `/ajustes`. [RF-02] [RF-03] [RF-11] |
| `/ajustes` · Ajustes | Ofrece «Sistema», «Claro» y «Oscuro». Cambiar el tema conserva la sección. Volver desde Ajustes conduce a Inicio; desde Inicio se respeta la salida normal de la plataforma. [RF-03] [RF-04] [RF-05] [RF-09] [RF-10] |

Los destinos son internos. La selección de sección constituye una única fuente de verdad para el contenido y la barra inferior. Pulsar el destino ya activo conserva la pantalla; un reintento de consulta o guardado tampoco cambia la selección. [RF-03] [RF-10] [RF-11]

### Localización [RF-01] a [RF-11]

`lib/l10n/app_es.arb` es el catálogo fuente. La aplicación declara `es` como idioma activo y soportado, incluidos los delegados de controles estándar. Las claves están en inglés; el texto visible y la semántica accesible, en español. Los errores técnicos se traducen por tipo de operación. [Localización oficial de Flutter](https://docs.flutter.dev/ui/internationalization)

| Grupo de claves | Mensajes o etiquetas |
|---|---|
| `startupLoading`, `startupReadFailed`, `startupWriteFailed`, `startupTimedOut` | «Abriendo los datos del dispositivo», «No se pudo acceder a los datos de este dispositivo», «No se pueden guardar cambios en este dispositivo», «No se pudo confirmar el acceso a los datos a tiempo». [RF-01] [RF-06] [RF-08] |
| `retry`, `home`, `settings`, `openSettings` | «Reintentar», «Inicio», «Ajustes», «Abrir Ajustes». La etiqueta accesible distingue las acciones cuando el contexto lo exige, por ejemplo, «Reintentar guardar la apariencia». [RF-02] [RF-03] [RF-07] [RF-10] [RF-11] |
| `homeLoading`, `homeEmpty`, `homeQueryFailed` | «Consultando las mascotas», «Aún no tienes mascotas registradas», «No se pudo consultar si hay mascotas registradas». [RF-02] [RF-11] |
| `appearance`, `themeSystem`, `themeLight`, `themeDark`, `themeSaving` | «Apariencia», «Sistema», «Claro», «Oscuro», «Guardando la apariencia». [RF-04] [RF-05] |
| `themeReadFailed`, `themeSaveFailed` | «No se pudo recuperar tu elección. Kora está usando la apariencia del dispositivo», «No se guardó el cambio de apariencia». [RF-09] [RF-10] |

### Material 3 y componentes [RF-02] a [RF-11]

**Dirección visual.** Una cartilla de cuidados de lectura rápida: títulos alineados a la izquierda, fondo claro con un matiz violeta y una única familia tipográfica. El violeta identifica acciones y selección; el rojo se reserva para fallos. En Inicio, el mensaje vacío y su acción forman un solo bloque. En Ajustes, las tres opciones se presentan como filas seleccionables con espacio para texto ampliado.

| Token Material 3 | Claro | Oscuro | Aplicación |
|---|---|---|---|
| `surface` / `onSurface` | `#FAF9FD` / `#252332` | `#201E28` / `#F3EFF9` | Fondo y texto principal. Contraste calculado de 14,68:1 y 14,50:1. [RF-02] [RF-04] [RF-08] |
| `primary` / `onPrimary` | `#5F4393` / `#FFFFFF` | `#D5BCFF` / `#32204C` | Acción principal, foco y controles activos. Contraste de 7,75:1 y 8,62:1. [RF-02] [RF-03] [RF-05] |
| `primaryContainer` / `onPrimaryContainer` | `#EBDDFC` / `#32204C` | `#443154` / `#F4DDFF` | Indicador del destino seleccionado. Contraste de 11,25:1 y 9,17:1. [RF-03] [RF-04] |
| `error` sobre `surface` | `#941F3C` / `#FAF9FD` | `#FFAAC0` / `#201E28` | Mensaje e icono de fallo. Contraste de 7,95:1 y 9,21:1. [RF-06] [RF-09] [RF-10] [RF-11] |

**Tipografía y medidas.** Roboto empaquetada como recurso local con licencia, disponible desde el primer uso en ambas plataformas. Título de sección 28/36 y peso 600; subtítulo 20/28 y 600; cuerpo 16/24 y 400; acción 16/24 y 600. Los pares indican tamaño e interlínea a escala normal. Espaciados de 4, 8, 12, 16, 24 y 32 unidades lógicas; margen horizontal de 20; objetivo táctil mínimo de 48 × 48. El texto respeta la escala del dispositivo. Los controles crecen en altura y el contenido admite desplazamiento vertical. [RF-02] [RF-03] [RF-05] [RF-06] [RF-10] [RF-11]

| Componente | Contrato observable |
|---|---|
| `SectionLayout` | Organiza título, contenido y acciones. Permite leer el último control con texto máximo y conserva las áreas seguras de pantalla. [RF-02] [RF-03] [RF-05] |
| `NavigationShell` | Dos destinos con icono, etiqueta y estado semántico seleccionado. La selección añade un indicador de forma y el contenido conserva su posición al cambiar el tema. [RF-03] [RF-04] |
| `StatusPanel` | Recibe un estado de espera, información o error, mensaje localizado y acción opcional. El fallo se diferencia por icono y texto. Los cambios se anuncian una vez al lector de pantalla. [RF-02] [RF-06] [RF-07] [RF-08] [RF-10] [RF-11] |
| Selector de apariencia | Tres filas con marca de selección y estado semántico. Durante el guardado conserva la marca previa, indica progreso y evita envíos duplicados. Permite confirmar «Sistema» ante una preferencia ilegible. [RF-04] [RF-05] [RF-09] [RF-10] |

## 6. Decisiones técnicas justificadas

| Decisión | Alternativa considerada | Justificación |
|---|---|---|
| Una conexión Drift de sesión en el directorio privado y apertura en segundo plano. [RF-01] [RF-06] [RF-07] | Abrir SQLite desde cada pantalla o alojar la base en caché. | La conexión compartida permite clasificar fallos de forma uniforme. El directorio de soporte es apropiado para persistencia y la espera puede dibujarse mientras trabaja SQLite. |
| Metadato local `empty` creado una sola vez. [RF-02] [RF-11] | Crear una tabla parcial de mascotas o devolver siempre cero. | La elección acordada proporciona una consulta real y comprobable sin fijar prematuramente el modelo de perfiles. Un error sigue siendo distinguible de un resultado vacío. |
| Escritura de comprobación en una fila dedicada. [RF-01] [RF-06] [RF-09] | Usar como prueba el guardado de la preferencia actual. | La fila dedicada prueba el commit incluso en primera apertura y protege el valor de una preferencia ilegible. |
| Controladores Riverpod con estados explícitos, generación de código solo donde la requiere Drift. [RF-04] [RF-05] [RF-06] [RF-07] [RF-09] [RF-10] | Un único estado global de carga o generar modelos y providers adicionales. | El fallo crítico, la lectura degradada y el guardado pendiente tienen consecuencias distintas. Tipos Dart y providers manuales bastan para representarlas. |
| Aplicar el tema después del commit y conservar la selección pendiente durante el reintento. [RF-05] [RF-10] | Previsualizar el tema y revertirlo al fallar. | La apariencia visible coincide con la última elección confirmada y evita un cambio visual engañoso. |
| Navegación interna de dos destinos, catálogo español y fuente empaquetada. [RF-02] [RF-03] [RF-04] [RF-08] | Añadir un paquete de rutas o descargar recursos visuales al abrir. | Los dos destinos comparten un único estado de selección. Todos los recursos necesarios para esperar, navegar y recuperar el acceso están disponibles en modo avión. |

**Dependencias propuestas para el futuro manifiesto.** Flutter y sus paquetes de Material 3, localización y pruebas compatibles con el SDK seleccionado; `flutter_riverpod`, `drift`, `path_provider` e `intl`; `drift_dev` y `build_runner` para desarrollo. `gen-l10n` genera las traducciones. La decisión de versiones debe quedar fijada con una combinación compatible con Dart 3.x y registrada en el archivo de bloqueo del proyecto. El artículo 1 exige reflejar expresamente cualquier paquete adicional también en la spec antes de añadirlo. [RF-01] [RF-03] [RF-05] [RF-06] [Instalación de Drift](https://drift.simonbinder.eu/setup/) · [Generación de localizaciones](https://docs.flutter.dev/ui/internationalization)

El manifiesto declara `material_ui` como dependencia directa. Así, `gen-l10n` importa `GlobalMaterialLocalizations` desde `material_ui` y la aplicación puede usar los delegados generados para los controles en español.

## 7. Estrategia de pruebas y evidencia de aceptación

**Desarrollo.** Ejecutar las pruebas automatizadas en host y el recorrido de aceptación en un emulador o dispositivo Android (T25).

**Estabilización previa a Release v1.0.** Reservar para este hito cualquier configuración nativa exclusiva de Apple en `ios/`, la compilación en macOS con Xcode y CocoaPods y la validación en simulador o dispositivo iOS (T26).

| Nivel | Escenario y evidencia exigida | Cobertura |
|---|---|---|
| Drift · esquema y acceso | Con `NativeDatabase.memory()`, crear v1, verificar las filas iniciales y confirmar el cambio real de `probe_bit`. Activar `PRAGMA query_only = ON` después de crear el esquema: la lectura debe pasar y la escritura producir el fallo correspondiente. Comprobar que ningún dato de usuario cambió. | [RF-01] [RF-06] [RF-07] |
| Drift · preferencia | Probar ausencia de fila, los tres valores válidos y un valor desconocido inyectado en la base real. Consultar los datos antes y después del arranque degradado para demostrar que valor y fecha permanecen intactos. Confirmar que elegir «Sistema» explícitamente sí reemplaza el valor tras el commit. | [RF-04] [RF-05] [RF-09] [RF-10] |
| Drift · estado de Inicio | Leer la fila `empty`; después eliminarla en la base de prueba y comprobar `QueryFailed`. Restituirla y reintentar. En ningún momento el fallo puede convertirse en cero mascotas. | [RF-02] [RF-11] |
| Riverpod · arranque | Observar estados públicos con apertura controlada y reloj de prueba. A los 9,999 s sigue en espera; a los 10 s aparece el aviso. Pulsar varias veces, completar el intento anterior fuera de plazo y comprobar que solo el intento vigente puede abrir Inicio. Cubrir fallo de lectura, escritura y recuperación sin preferencia previa. | [RF-01] [RF-06] [RF-07] [RF-08] |
| Riverpod · guardado | Retener la confirmación de guardado y observar que la selección anterior sigue activa. Simular fallo en el límite del repositorio, reintentar y confirmar una sola escritura exitosa. Verificar también el nuevo tema del dispositivo si se eligió «Sistema» durante la operación. | [RF-04] [RF-05] [RF-09] [RF-10] |
| Widgets · navegación e idioma | Recorrer espera → Inicio vacío → «Abrir Ajustes» → Inicio. Repetir con fallo local de Inicio y comprobar que Ajustes abre. Ejecutar con el dispositivo en otro idioma y verificar el texto y la semántica en español, incluido qué destino está seleccionado. | [RF-01] [RF-02] [RF-03] [RF-06] [RF-07] [RF-11] |
| Widgets · apariencia y accesibilidad | Comprobar tokens para ambos temas, contraste por pareja, estilos por función y selección adicional al color. Cambiar luminosidad durante la espera, en el aviso y durante el segundo plano. Al reanudar, verificar el primer fotograma y la sección. Comprobar mensajes completos y acciones alcanzables en un dispositivo estrecho con texto ampliado. | [RF-02] [RF-03] [RF-04] [RF-05] [RF-06] [RF-08] [RF-09] [RF-10] [RF-11] |
| Disco y Android | Abrir un archivo temporal, guardar «Oscuro», cerrar realmente la conexión y reabrir el mismo archivo. Usar aparte un archivo ilegible o inválido y comprobar que se conserva tras fallar. En Android validar instalación nueva en modo avión, reapertura, segundo plano, lector de pantalla y tamaño máximo de texto del sistema. | [RF-01] [RF-03] [RF-04] [RF-05] [RF-06] [RF-07] [RF-08] [RF-09] [RF-10] [RF-11] |

Los dobles de prueba se limitan a fronteras como el reloj o un repositorio pendiente para controlar el orden de los eventos. Las consultas y transacciones se prueban con SQLite real. Antes del cierre se exige regenerar los artefactos de Drift que correspondan, comprobar formato, ejecutar `dart analyze --fatal-infos`, obtener la suite completa en verde con `flutter test --no-pub` y revisar el alcance en Git. [RF-01] a [RF-11]
