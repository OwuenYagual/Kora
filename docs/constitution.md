# Constitución de Kora

1. **Stack.** La app usa Flutter con Dart 3.x y Riverpod para el estado.<br>Todo paquete adicional requiere aprobación explícita en la especificación y el diseño.
2. **Especificación.** Todo cambio en `lib/` o `supabase/migrations/` exige una especificación `APPROVED` o `IN_PROGRESS`.<br>Antes de editar, debe existir una tarea pendiente en `tasks.md` que cubra el cambio.
3. **Lógica e interfaz.** Toda regla sanitaria o de higiene reside en `domain/`. Los widgets acceden al estado mediante Riverpod.<br>Quedan prohibidas las consultas SQL y las llamadas de red desde widgets.
4. **Persistencia.** Todo registro sanitario o de higiene se puede consultar y modificar sin conexión mediante Drift (SQLite).<br>Todo cambio se guarda primero en el dispositivo y después se sincroniza con Supabase.
5. **Pruebas.** Toda regla de dominio debe tener una prueba de su comportamiento y toda la suite debe pasar antes de cerrar la tarea.<br>Los repositorios Drift y los cursores se prueban con `NativeDatabase.memory()`. Queda prohibido simular consultas SQL.
6. **Recordatorios.** Todo aviso se programa en el dispositivo con una ventana móvil de 7 a 14 días y un máximo de 64 avisos pendientes en iOS.<br>Editar una dosis exige reprogramar su aviso. Completarla exige cancelarlo.
7. **Pautas médicas.** Toda pauta de medicación debe ser introducida por el usuario.<br>Queda prohibido calcular dosis por peso o emitir recomendaciones clínicas.
8. **Idioma.** Todo el código fuente, el SQL, las pruebas y los mensajes de commit se escriben en inglés.<br>Todo mensaje visible, incluidos errores y notificaciones, se define en español en `lib/l10n/`.
