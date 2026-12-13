# AGENTS.md — Kora

## Proyecto
**Kora** es una aplicación móvil *Local-First* para el control sanitario y de higiene de mascotas (vacunas, medicamentos, tratamientos activos, desparasitaciones y baños). Stack técnico: **Flutter (Dart 3.x)**, **Riverpod**, **Drift (SQLite)** como fuente primaria de verdad en el dispositivo, **Supabase (PostgreSQL, Auth y Storage)** para respaldo y sincronización incremental, y **notificaciones locales nativas** (`flutter_local_notifications`).

## Comandos
- **Ejecutar app:** `flutter run -d <id_android>`
- **Generación de código (Drift/Riverpod/Freezed):** `dart run build_runner build --delete-conflicting-outputs`
- **Formato:** `dart format --output=none --set-exit-if-changed .`
- **Análisis estático:** `dart analyze --fatal-infos`
- **Test puntual de spec:** `flutter test test/features/{feature}/{target}_test.dart`
- **Suite completa de tests:** `flutter test --no-pub`
- **Nueva migración Supabase:** `supabase migration new <migration_name>`
- **Auditoría Git:** `git status --short && git diff --stat`

## Convenciones de nombres
- **Archivos:** `snake_case.dart` (`vaccine_repository.dart`, `pet_card.dart`).
- **Código Dart:** `PascalCase` para clases, widgets y modelos; `camelCase` para variables y métodos.
- **Base de datos (Drift y PostgreSQL):** `snake_case` para tablas, columnas e índices.

## Reglas operativas
- **Jerarquía de verdad:** Lee `docs/constitution.md` y la spec activa (`spec.md`, `plan.md`, `tasks.md`) antes de planificar o tocar código. `docs/constitution.md` prevalece sobre cualquier otro documento.
- **Anclaje SDD (No Spec, No Code):** Prohibido crear o modificar archivos en `lib/` o `supabase/migrations/` sin una especificación aprobada (`APPROVED` o `IN_PROGRESS`) y una tarea pendiente (`- [ ]`) en `tasks.md`.
- **Cero deriva silenciosa (*Zero Silent Drift*):** Si encuentras una contradicción técnica con `constitution.md`, `spec.md` o `plan.md`, detente inmediatamente, documenta el conflicto y espera confirmación humana antes de escribir código.
- **Diseño de interfaz:** Consulta la skill de diseño móvil instalada en `.agents/skills/` al redactar la sección de UI en `plan.md` o implementar vistas en `lib/features/{feature}/presentation/`.
- **Entorno y manifiestos:** No añadas paquetes en `pubspec.yaml`, alteres `AndroidManifest.xml` / `Info.plist` ni edites migraciones SQL ya aplicadas sin aprobación explícita en `plan.md`.
- **Pruebas tácticas:** Prueba repositorios Drift y cursores de sincronización usando SQLite en memoria (`NativeDatabase.memory()`, sin mockear consultas SQL), usa *stubs* de *platform channels* para `flutter_local_notifications` y cubre casos borde de fechas en recurrencias (cambios de zona horaria, fin de mes/año y límite de ventana móvil).

## Control de versiones (Git)
- **Ramas por especificación:** Trabaja siempre en ramas creadas desde `main` con el formato `<tipo>/spec-{id}-{slug}` (ej. `feat/spec-001-pet-profiles`, `fix/spec-003-vaccine-reminder`). Prohibido hacer commit directamente a `main`.
- **Commits atómicos:** Realiza **un commit por cada tarea completada** en `tasks.md`, incluyendo el archivo `tasks.md` actualizado (`- [x]`) dentro del mismo commit.
- **Formato de mensajes:** `<tipo>(<feature>): <resumen imperativo en inglés> [SPEC-{id}]`
  - Tipos válidos: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `db`.
  - Ejemplo: `feat(medications): schedule 14-day sliding window local notifications [SPEC-002]`
- **Higiene de staging:** Prohibido añadir a *staging* archivos `.env`, claves privadas, bases de datos `.sqlite` de prueba, carpetas de build o estado local de agentes (logs, sesiones o sobrescrituras locales). Solo se versionan configuraciones declarativas compartidas del proyecto.

## Al terminar cualquier tarea o especificación
Durante el desarrollo, ejecutar las verificaciones de host de los pasos 2 y 3. Cuando corresponda compilar, ejecutar la app o realizar QA visual y funcional, usar únicamente Android (emulador o dispositivo físico). Diferir la configuración nativa exclusiva de Apple y toda validación de iOS a la estabilización previa a Release v1.0. Mantener el código compartido compatible con ambas plataformas.
1. Si se modificaron tablas de Drift, *providers* de Riverpod o modelos Freezed, ejecutar `dart run build_runner build --delete-conflicting-outputs`.
2. Ejecutar `dart format --output=none --set-exit-if-changed .` y `dart analyze --fatal-infos`, verificando cero errores y cero advertencias.
3. Ejecutar `flutter test --no-pub` y confirmar que toda la suite pasa en verde.
4. Revisar `git status --short` para confirmar que solo se tocaron archivos dentro del alcance de la tarea y que no hay credenciales expuestas.
5. Marcar la tarea como completada (`- [x]`) en `docs/specs/{spec-id}/tasks.md` y registrar el commit atómico correspondiente.
