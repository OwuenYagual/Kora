# SPEC-003 · Registro e historial de vacunas

**Estado:** APPROVED

## Contexto y objetivo

Quien lleva el carné de una mascota necesita consultar qué vacunas recibió, cuándo se aplicaron y qué fechas quedaron anotadas para otras dosis. Kora permitirá transcribir el carné, corregirlo y distinguir las dosis previstas de las que la persona confirmó como completadas, incluso en modo avión.

SPEC-003 amplía las entradas de Inicio y la ficha de SPEC-002 (RF-07 y RF-08). Ambas ofrecen acceso a «Vacunas». La ficha también reúne las próximas dosis de esa mascota. Se conservan el registro de la primera mascota de SPEC-002, la navegación principal y la apariencia de SPEC-001.

Una **aplicación** es una dosis ya recibida. La **próxima dosis** es una fecha opcional que la persona anota en una aplicación. Una dosis **sin completar** carece de confirmación en Kora, incluso si su fecha ya pasó. Solo se muestra como **completada** cuando la persona identifica otra aplicación guardada como cumplimiento de esa previsión. Estas indicaciones describen el carné y no determinan la protección de la mascota.

## Usuarios

Personas que cuidan de una o varias mascotas, incluidas quienes transcriben un carné antiguo, desconocen el nacimiento de la mascota o utilizan TalkBack.

## Historias de usuario

- Como persona que transcribe un carné, quiero registrar el nombre y la fecha de cada vacuna, añadir observaciones y dejar la próxima fecha en blanco si la desconozco.
- Como persona que cuida de dos mascotas con el mismo nombre, quiero reconocer a cuál pertenece cada historial al abrirlo desde Inicio o desde su ficha.
- Como persona que revisa la ficha antes de una consulta, quiero ver las próximas dosis sin completar en orden de fecha, incluidas las fechas que ya pasaron.
- Como persona que registra otra aplicación, quiero decidir si corresponde a una dosis prevista y conservar tanto la fecha prevista como la real.
- Como persona que corrige el carné, quiero revisar posibles duplicados y distinguir qué entrada voy a editar o eliminar.

## Flujos principales

1. **Abrir el historial.** En Inicio, la persona elige «Vacunas» en la entrada de su mascota o abre su ficha y elige «Vacunas». Al volver desde el historial regresa al punto de entrada.
2. **Registrar una aplicación.** La persona elige «Registrar vacuna», introduce nombre y fecha de aplicación y, si lo desea, observaciones y próxima fecha. Al guardar, puede revisar una coincidencia o confirmar que quiere conservar ambas entradas.
3. **Confirmar una dosis prevista.** Si hay una previsión compatible, la persona elige cuál corresponde a la nueva aplicación o continúa sin vincularla. Tras guardar con éxito, el historial conserva ambas aplicaciones y la ficha deja de incluir únicamente la previsión completada. La nueva aplicación puede tener su propia próxima fecha.
4. **Consultar y corregir.** Desde «Próximas dosis» en la ficha o desde el historial, la persona abre el detalle de una aplicación. Puede corregir los datos, cambiar o quitar una próxima fecha sin completar y volver al detalle tras guardar.
5. **Eliminar una entrada.** Desde el detalle, la persona comprueba la mascota, la vacuna, la fecha y cualquier efecto sobre una dosis vinculada. Si cancela, permanece en el detalle. Tras eliminar, vuelve a la lista de origen.

## Requisitos funcionales

| ID | Requisito | Criterios de aceptación en notación EARS |
|---|---|---|
| **RF-01** | Acceso y regreso | **Cuando** la persona elija «Vacunas» desde la ficha o desde Inicio, **Kora deberá** abrir el historial de la mascota elegida. El historial, el detalle y los formularios se mostrarán sin barra inferior. Volver desde el historial recuperará el origen. Volver desde el detalle recuperará el historial o la ficha si se abrió desde «Próximas dosis». |
| **RF-02** | Historial vacío | **Cuando** una consulta completa confirme cero aplicaciones, **Kora deberá** mostrar «Aún no hay vacunas registradas para esta mascota» y «Registrar vacuna». **Mientras** el resultado sea desconocido o incompleto, **deberá** mostrar la espera o el aviso correspondiente. |
| **RF-03** | Nombre de la vacuna | **Cuando** se registre o edite una aplicación, **Kora deberá** exigir un nombre de texto libre de 1 a 80 caracteres visibles tras quitar los espacios exteriores. **Si** queda vacío o supera el límite, **deberá** identificar el campo, conservar la entrada completa e impedir guardar hasta corregirlo. |
| **RF-04** | Fecha de aplicación | **Al guardar** un alta o una edición, **Kora deberá** exigir una fecha existente hasta el día local vigente inclusive. **Si** se conoce el nacimiento, admitirá desde ese mismo día. Ante una fecha inválida señalará el campo y conservará los datos para corregirlos. Cambiar el nacimiento en la ficha conservará intacto el historial existente. |
| **RF-05** | Próxima dosis opcional | **Cuando** la persona anote, cambie o quite una próxima fecha, **Kora deberá** admitir el campo vacío o una fecha existente estrictamente posterior a la aplicación, aunque ya haya pasado. Al editar la aplicación volverá a comprobar esa relación. **Si** hay un error, identificará el campo y conservará los valores. Las fechas se introducirán manualmente. |
| **RF-06** | Alta confirmada | **Cuando** la persona elija «Registrar vacuna», **Kora deberá** abrir el alta para esa mascota. Tras validar los datos, comprobará posibles duplicados (RF-15) y, si se continúa, las dosis previstas (RF-16). **Al confirmarse** el guardado, volverá al historial con una sola entrada nueva, incluso tras pulsaciones repetidas. |
| **RF-07** | Orden del historial | **Cuando** haya aplicaciones, **Kora deberá** mostrarlas de la fecha de aplicación más reciente a la más antigua. A igual fecha aparecerá primero la última registrada. Editar no cambiará el orden de registro. Cada entrada mostrará nombre, fecha aplicada y, si existe, próxima fecha con «Completada» cuando corresponda. Se mantendrá «Registrar vacuna». |
| **RF-08** | Detalle | **Cuando** se abra una entrada, **Kora deberá** mostrar la mascota, el nombre de la vacuna, la fecha aplicada, las observaciones guardadas y la próxima fecha o «Sin especificar». **Si** se confirmó el cumplimiento, distinguirá la fecha prevista y la fecha real de la aplicación que la completó. Ofrecerá «Editar» y «Eliminar vacuna». |
| **RF-09** | Edición | **Cuando** la persona elija «Editar», **Kora deberá** presentar los valores guardados y comprobar RF-03 a RF-05, RF-14 y RF-15 antes de guardar. **Al confirmarse** el cambio, actualizará el detalle, el orden del historial y «Próximas dosis» sin crear otra entrada. Una edición por sí sola nunca confirmará el cumplimiento de otra dosis. |
| **RF-10** | Eliminación confirmada | **Cuando** se elija «Eliminar vacuna», **Kora deberá** identificar mascota, vacuna, fecha y ordinales aplicables, explicar el efecto sobre cualquier dosis vinculada y ofrecer «Cancelar» o «Eliminar». Cancelar o volver conservará el detalle. **Al confirmarse** la eliminación, retirará solo esa aplicación y su propia previsión, aplicará RF-16 y volverá a la lista de origen. |
| **RF-11** | Salida y cancelación | **Si** se usa el botón o gesto de volver con cambios pendientes, **Kora deberá** ofrecer «Seguir editando» o «Descartar cambios». Sin cambios o al descartar, volverá del alta al historial y de la edición al detalle guardado. Cerrar una pregunta de duplicado o cumplimiento devolverá al formulario con los datos intactos. **Mientras** se guarda o elimina, mantendrá la pantalla hasta conocer el resultado. |
| **RF-12** | Consulta incompleta o fallida | **Si** algunas entradas son ilegibles, **Kora deberá** conservarlas, advertir «Historial incompleto» en el historial y en «Próximas dosis», ofrecer «Reintentar» y permitir altas y operaciones sobre entradas legibles. Las comprobaciones de coincidencias se limitarán a los datos disponibles y se advertirá de esa limitación. **Si** falla toda la consulta o ninguna entrada es legible, bloqueará los cambios en ese historial hasta recuperar el acceso. Todo fallo identificará la información inaccesible y permitirá reintentar o volver. |
| **RF-13** | Fallo al modificar datos | **Si** falla un alta, edición o eliminación, **Kora deberá** identificar la operación fallida, conservar la última versión confirmada del historial y las previsiones, y permitir reintentar. En alta y edición conservará los valores introducidos. Para reintentar una eliminación volverá a pedir confirmación. |
| **RF-14** | Observaciones | **Cuando** se registre o edite una aplicación, **Kora deberá** permitir añadir, corregir o quitar observaciones de hasta 500 caracteres visibles tras quitar los espacios exteriores. Un valor en blanco se considerará ausente. **Si** supera el límite, señalará el campo e impedirá guardar sin truncar la entrada. |
| **RF-15** | Posible duplicado | **Si** otra aplicación de la misma mascota coincide en fecha de aplicación y nombre, ignorando mayúsculas, minúsculas y espacios exteriores, **Kora deberá** advertir de la coincidencia. «Revisar» conservará el formulario. «Guardar de todas formas» permitirá continuar con registros independientes. En edición se excluirá el propio registro. |
| **RF-16** | Cumplimiento manual | **Cuando** se registre otra aplicación de la misma mascota y nombre según RF-15, **Kora deberá** ofrecer las previsiones sin completar de aplicaciones anteriores a la nueva, identificadas por sus fechas de aplicación y previsión. Permitirá seleccionar una o continuar sin vincular ninguna. **Solo si** la persona confirma la correspondencia y se guarda el alta, marcará esa previsión como «Completada» y conservará la fecha prevista original. Se aplicarán las reglas de continuidad siguientes. |
| **RF-17** | Próximas dosis en la ficha | **Cuando** se abra la ficha, **Kora deberá** reunir en «Próximas dosis» las fechas anotadas sin completar de esa mascota, incluidas las pasadas, de la más antigua a la más futura. A igual fecha seguirá el orden del historial. Cada entrada identificará la vacuna y la fecha prevista y abrirá el detalle de la aplicación de origen. **Si** una consulta completa confirma que no hay ninguna, mostrará «No hay próximas dosis sin completar». |
| **RF-18** | Acceso directo e identificación | **Cuando** Inicio muestre una mascota, **Kora deberá** ofrecer «Vacunas» en su entrada, manteniendo el acceso a la ficha. Durante todo el recorrido mostrará y anunciará el nombre, la especie y el ordinal de la mascota según SPEC-002. **Si** coinciden nombre de vacuna y fecha según RF-15, mostrará y anunciará también su posición entre las coincidencias por orden del historial, por ejemplo «1 de 2», incluso al confirmar la eliminación. Los ordinales no alterarán los nombres guardados. |

### Continuidad de una dosis completada (RF-16)

- La aplicación real puede ser anterior, igual o posterior a la fecha prevista. La coincidencia de nombre o el paso del tiempo nunca completan una dosis por sí solos.
- Si se elimina la aplicación que confirmó el cumplimiento, la previsión original vuelve a «Próximas dosis». Si se elimina la aplicación que contenía la previsión, la aplicación real permanece en el historial.
- Si una edición rompe la coincidencia de nombre, invierte o iguala el orden de las aplicaciones, o cambia o quita la fecha prevista ya completada, Kora explicará el efecto y pedirá confirmación antes de desvincularlas. Al cancelar conservará el formulario. Al guardar conservará las dos aplicaciones y la previsión afectada volverá a «Próximas dosis» si conserva una fecha. Las demás correcciones conservarán la relación.

## Requisitos no funcionales

- **RNF-01 · Autonomía y persistencia.** En modo avión se podrán registrar, consultar, editar y eliminar aplicaciones. Tras cerrar por completo y reabrir Kora sin conexión, se recuperarán los cambios confirmados, incluidas las observaciones, las eliminaciones y las confirmaciones de dosis. Las fechas anotadas conservarán su día, mes y año al cambiar de zona horaria.
- **RNF-02 · Respuesta durante operaciones pendientes.** Mientras una operación siga pendiente, se mostrará «Cargando…», «Guardando…» o «Eliminando…» según corresponda. Las pulsaciones repetidas durante la espera producirán un único resultado. Al finalizar, el resultado o el error será visible sin tener que volver a abrir el historial.
- **RNF-03 · Accesibilidad.** Con TalkBack en Android se podrán recorrer los flujos completos, identificar mascotas y vacunas por sus ordinales, distinguir las fechas previstas de las reales, revisar duplicados, elegir una previsión, reconocer un historial incompleto, reconocer los campos obligatorios, escuchar los errores y cancelar o confirmar una eliminación. Con texto al máximo se podrán leer los mensajes y alcanzar todas las acciones, mediante desplazamiento si hace falta. Los objetivos táctiles medirán al menos 48 × 48 unidades lógicas.
- **RNF-04 · Idioma y coherencia visual.** Los textos, errores y anuncios accesibles estarán en español incluso si el dispositivo está en otro idioma. Se respetará la apariencia elegida en SPEC-001 y se identificarán errores y selecciones mediante una señal adicional al color.
- **RNF-05 · Integridad y aislamiento.** Cada aplicación pertenecerá únicamente a la mascota elegida, incluso si otra comparte nombre y especie o si la ficha cambia de nombre. Tras una interrupción se recuperará la versión anterior o la nueva completa, sin datos parciales ni altas repetidas. El alta y el cumplimiento confirmado se conservarán juntos. Ninguna operación sobrescribirá entradas ilegibles.
- **RNF-06 · Android-First.** La compilación, ejecución y validación móvil activa se realizarán únicamente en Android, en emulador o dispositivo físico. Se conservará la compatibilidad compartida con Android e iOS. La configuración nativa exclusiva de Apple y toda validación en iOS se difieren a la estabilización previa a Release v1.0.

## Casos límite

| Escenario | Resultado observable |
|---|---|
| Ficha anterior a SPEC-003 sin vacunas | La ficha y la apariencia se conservan. Tras confirmar la consulta, la ficha indica que no hay próximas dosis y el historial ofrece registrar la primera vacuna. |
| Dos mascotas se llaman «Luna» y son de la misma especie | Desde Inicio y desde la ficha, «Luna, Gato, 2 de 2» abre el mismo historial. TalkBack identifica a la segunda mascota y al volver se recupera el origen. |
| Nombre de 80 caracteres y observaciones de 500 | Se aceptan. Con 81 o 501 respectivamente, el campo se señala y el contenido se conserva íntegro. Un nombre de solo espacios se rechaza. |
| Aplicación el día del nacimiento, el día anterior o con nacimiento desconocido | Se admite el mismo día y se rechaza el anterior. Sin nacimiento conocido se comprueba que la fecha exista y no sea futura. Corregir después el nacimiento conserva las entradas anteriores. |
| Aplicación el 31 de diciembre y previsión el 1 de enero siguiente | Se admite si la aplicación ya ocurrió. Se rechazan una previsión para el mismo día y el 29 de febrero de un año no bisiesto. |
| Se guarda «Triple» y luego « TRIPLE » para la misma mascota y fecha | «Revisar» conserva los datos. Si se continúa, quedan dos entradas distinguibles por ordinal. Editar una entrada sin otra coincidencia no genera una advertencia por sí misma. |
| Hay previsiones de ayer, hoy y mañana y una aplicación sin previsión | La ficha muestra solo las tres fechas, en ese orden. Una fecha pasada permanece visible hasta que se confirme su cumplimiento, se retire o se elimine su aplicación de origen. |
| Dos aplicaciones anteriores tienen previsiones para la misma vacuna | La persona puede elegir una o ninguna. Solo la elegida sale de «Próximas dosis» tras el guardado. La otra conserva su estado. |
| Se previó una dosis para el 10 de julio y se registra el 12 de julio | Al confirmar la relación, el detalle conserva el 10 como fecha prevista y muestra el 12 como fecha real. Si se continúa sin vincular, el 10 sigue en la ficha. |
| Se cancela la pregunta de cumplimiento, falla el alta o se interrumpe el guardado | Cancelar o fallar deja la previsión intacta. Tras una interrupción se recuperan juntos la aplicación confirmada y su efecto en la previsión, o ninguno de los dos. |
| Se elimina la aplicación que completó una dosis | La confirmación explica que volverá la previsión anterior. Al cancelar nada cambia. Al eliminar, la previsión reaparece una sola vez. |
| Se elimina la última aplicación | El historial y la sección de próximas dosis muestran sus respectivos estados vacíos tras confirmar el resultado. |
| Una entrada resulta ilegible | Se conserva la entrada afectada, se anuncia que falta información y se permite registrar y operar sobre las legibles. Si solo quedan entradas ilegibles, se bloquean los cambios y se ofrece «Reintentar». |
| Falla toda la consulta | Se mantiene accesible el resto de la ficha. El historial y la sección de próximas dosis muestran el fallo, sin comunicar estados vacíos ni permitir cambios hasta recuperar el acceso. |

## Fuera de alcance

- Notificaciones locales, permisos para avisos, calendario global y programación de citas independientes de una aplicación.
- Cálculo de refuerzos, recomendaciones clínicas, certificación de vigencia o inferencia de protección.
- Cambios en la gestión de perfiles, historial sanitario unificado, medicamentos, tratamientos, desparasitaciones y baños.
- Cuentas, sincronización y respaldo remoto.
- Configuración nativa exclusiva de Apple y validación de iOS hasta la estabilización previa a Release v1.0.

## Criterios de finalización

Estos criterios se verificarán en host y, para la aceptación móvil, exclusivamente en Android conforme a RNF-06.

1. En modo avión se completa el alta, la consulta, la edición y la eliminación desde ambos accesos. Al volver se recupera el origen y al reabrir se conservan los cambios confirmados. [RF-01] [RF-02] [RF-06 a RF-11] [RF-18] [RNF-01]
2. Se verifican los límites de texto, la fecha de nacimiento conocida y desconocida, los cambios de año y zona horaria, las fechas inexistentes y los duplicados en alta y edición. [RF-03 a RF-05] [RF-14] [RF-15] [RNF-01]
3. Se verifica el orden de las previsiones, incluidas las pasadas, y su correspondencia con el historial al confirmar, omitir, cancelar, editar o eliminar una aplicación. Se distinguen la fecha prevista y la real. [RF-07 a RF-11] [RF-16] [RF-17]
4. Se distinguen espera, vacío, fallo parcial y fallo total. Interrumpir o reintentar una operación conserva las aplicaciones y sus vínculos sin duplicados accidentales ni cambios en otras mascotas. [RF-02] [RF-12] [RF-13] [RF-16] [RNF-02] [RNF-05]
5. Se recorren ambos accesos y las confirmaciones con TalkBack y texto al máximo, en claro y oscuro, con el dispositivo en un idioma distinto del español. Se distinguen mascotas homónimas y vacunas coincidentes. [RF-15 a RF-18] [RNF-03] [RNF-04]

## Dudas abiertas

Ninguna.

## Clarificaciones

| Pregunta resuelta | Decisión acordada |
|---|---|
| ¿Qué datos admite una vacunación? | Nombre libre obligatorio de 1 a 80 caracteres visibles, fecha de aplicación obligatoria, próxima fecha opcional y observaciones opcionales de hasta 500 caracteres. [RF-03 a RF-05] [RF-14] |
| ¿Qué fechas se admiten? | Aplicación desde el nacimiento conocido hasta hoy, ambos incluidos. Próxima fecha estrictamente posterior a la aplicación, aunque haya pasado. Cambiar el nacimiento conserva el historial. [RF-04] [RF-05] |
| ¿Cómo se tratan los duplicados? | Para la misma mascota, nombre y fecha se ofrece «Guardar de todas formas» o «Revisar». Se ignoran mayúsculas, minúsculas y espacios exteriores y se excluye el registro editado. [RF-15] |
| ¿Cómo se completa una dosis prevista? | Al registrar otra aplicación se pregunta si corresponde a la previsión. Solo se marca como completada tras confirmación de la persona y guardado correcto. Se conserva la fecha prevista. [RF-16] |
| ¿Dónde se ven las fechas sin completar? | En «Próximas dosis» de la ficha, incluidas las fechas pasadas, en orden cronológico ascendente. [RF-17] |
| ¿Cómo se accede al historial y se distinguen las entradas? | Desde cada mascota en Inicio y desde su ficha, sin barra inferior en el recorrido de vacunas, con regreso al origen y ordinales visibles y anunciados por TalkBack. [RF-01] [RF-18] |
| ¿Qué se permite si hay datos ilegibles? | Ante un fallo parcial se conserva lo ilegible, se advierte de la limitación y se permiten altas y operaciones sobre entradas legibles. Ante un fallo total se bloquean los cambios y se ofrece reintentar. [RF-12] |
