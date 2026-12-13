# SPEC-004 · Control e historial de desparasitaciones

**Estado:** APPROVED

## Contexto y objetivo

Quien cuida de una mascota necesita saber cuándo se realizó su última desparasitación interna y su última desparasitación externa. Puede conocer la fecha de una aplicación antigua sin recordar el producto, o haber anotado una próxima fecha que después cambió. Kora permitirá consultar y corregir ese historial en modo avión y distinguir lo que se hizo de lo que se había previsto.

SPEC-004 conserva el inicio sin conexión, la navegación principal y la apariencia de SPEC-001. Amplía la entrada de cada mascota en Inicio y su ficha de SPEC-002 (RF-07 y RF-08) con acceso a «Desparasitaciones». Adopta de SPEC-003 la distinción entre fecha prevista y fecha real. El historial de vacunas y «Próximas dosis» conservan su contenido y comportamiento.

Una **aplicación** es una desparasitación que la persona declara realizada. La **cobertura** indica si se dirigió al control de parásitos internos o externos. El **tipo** puede ser «Interna», «Externa» o «Ambas». Una aplicación de tipo «Ambas» reúne las dos coberturas en un solo registro con una fecha real, un producto y unas observaciones comunes. La persona indica el nombre del **producto** o declara que lo desconoce.

Una **próxima aplicación** o **previsión** es una fecha opcional que la persona anota para una cobertura concreta. Permanece **sin completar** hasta que la persona confirma que otra aplicación guardada cumplió esa previsión. En «Ambas» cada cobertura tiene su propia fecha y estado de cumplimiento. La fecha anotada y el estado de cumplimiento no indican si la mascota está protegida.

## Usuarios

Personas que cuidan de una o varias mascotas, incluidas quienes transcriben registros incompletos, desconocen la fecha de nacimiento de la mascota, consultan la información sin conexión o utilizan TalkBack.

## Historias de usuario

- Como persona que cuida de una mascota, quiero registrar una desparasitación interna, externa o combinada para que el historial refleje cuántas aplicaciones se realizaron.
- Como persona que cuida de varias mascotas, quiero reconocer a cuál pertenece cada registro aunque dos mascotas compartan nombre y especie.
- Como persona que prepara una consulta, quiero identificar la última aplicación de cada cobertura, incluso cuando una misma aplicación cubrió las dos.
- Como persona que transcribe un carné, quiero anotar el producto utilizado o indicar que lo desconozco para conservar también los registros incompletos.
- Como persona que conoce las próximas fechas, quiero anotarlas y consultarlas por separado aunque las dos correspondan al mismo día.
- Como persona que registra una aplicación, quiero elegir qué previsiones cumplí, incluso si cambié de producto, y conservar tanto las fechas previstas como la real.
- Como persona que detecta un error, quiero corregir o eliminar la entrada elegida y conocer el efecto sobre las previsiones relacionadas.
- Como persona sin conexión, quiero cerrar y volver a abrir Kora y encontrar todos los cambios que confirmé.

## Flujos principales

1. **Consultar el historial.** La persona elige «Desparasitaciones» en Inicio o en la ficha. Recorre las aplicaciones desde la más reciente. La primera entrada «Interna» o «Ambas» corresponde a la última aplicación interna. Para la externa busca la primera «Externa» o «Ambas». Al volver recupera el punto de entrada.
2. **Registrar una desparasitación.** Elige «Registrar desparasitación», indica tipo y fecha e introduce el nombre del producto o selecciona «Desconozco el producto». Puede añadir observaciones y una próxima fecha por cobertura. Antes de guardar puede revisar posibles duplicados.
3. **Consultar próximas aplicaciones.** En «Próximas desparasitaciones» de la ficha consulta cada cobertura pendiente por separado. Si ambas proceden de una aplicación combinada, cualquiera de las dos abre el mismo detalle. Al volver recupera la ficha.
4. **Confirmar previsiones.** Durante el alta elige, para cada cobertura, una previsión anterior o ninguna. Por ejemplo, puede confirmar solo la interna y dejar pendiente la externa. Tras guardar, consulta la fecha prevista y la real de cada cumplimiento.
5. **Corregir una aplicación.** Abre el detalle, elige «Editar» y corrige los datos. Si retira una cobertura, revisa qué previsiones y vínculos se verán afectados antes de confirmar. Tras guardar vuelve al detalle actualizado.
6. **Eliminar una aplicación.** Comprueba la mascota y el registro, revisa las consecuencias para cada cobertura y cancela o confirma la eliminación del registro completo. Al eliminar vuelve a la lista de origen.
7. **Recuperarse de un error.** Identifica qué información falta o qué operación falló. Puede reintentar, conservar los datos introducidos y seguir con los cambios que se puedan verificar aunque un vínculo sea ilegible.

## Requisitos funcionales

| ID | Requisito | Criterios de aceptación en notación EARS |
|---|---|---|
| **RF-01** | Acceso y regreso | **Cuando** la persona elija «Desparasitaciones» en la entrada de una mascota en Inicio o en su ficha, **Kora deberá** abrir el historial correspondiente. El recorrido se mostrará sin barra inferior. Volver desde el historial recuperará el origen. Volver desde el detalle recuperará el historial o la ficha si se abrió desde «Próximas desparasitaciones». |
| **RF-02** | Identificación de la mascota | **Mientras** la persona consulte o modifique desparasitaciones, **Kora deberá** mostrar y anunciar el nombre, la especie y el ordinal aplicable según SPEC-002, incluso en las confirmaciones. |
| **RF-03** | Historial vacío | **Cuando** una consulta completa confirme cero aplicaciones, **Kora deberá** mostrar «Aún no hay desparasitaciones registradas para esta mascota» y ofrecer «Registrar desparasitación». Mientras el resultado sea desconocido o incompleto, mostrará la espera o el aviso correspondiente. |
| **RF-04** | Tipo de desparasitación | **Cuando** se registre o edite una aplicación, **Kora deberá** exigir una de tres opciones, «Interna», «Externa» o «Ambas». El alta comenzará sin selección. Si falta el tipo, señalará el campo e impedirá guardar. «Ambas» se guardará como una sola aplicación de dos coberturas con fecha, producto y observaciones comunes. |
| **RF-05** | Identificación del producto | **Al guardar** un alta o una edición, **Kora deberá** exigir exactamente una de dos alternativas, un nombre libre de 1 a 80 caracteres visibles tras quitar espacios exteriores o la selección expresa de «Desconozco el producto». Un campo vacío o de solo espacios no equivale a esa selección. Ante un valor inválido identificará el campo e impedirá guardar sin truncar el texto. |
| **RF-06** | Fecha de aplicación | **Al guardar** un alta o una edición, **Kora deberá** exigir una fecha existente hasta el día local vigente inclusive. Si se conoce el nacimiento, admitirá desde ese mismo día. Si la fecha es inválida, señalará el campo e impedirá guardar. Corregir después el nacimiento en la ficha conservará el historial existente. |
| **RF-07** | Observaciones opcionales | **Cuando** la persona añada, cambie o quite observaciones, **Kora deberá** admitir hasta 500 caracteres visibles tras quitar espacios exteriores. La persona podrá anotar aquí la cantidad administrada y la vía de administración. Un valor en blanco se considerará ausente. Si supera el límite, señalará el campo e impedirá guardar sin truncar la entrada. |
| **RF-08** | Próximas fechas manuales | **Cuando** se registre o edite una aplicación, **Kora deberá** admitir una fecha opcional por cada cobertura elegida. En «Ambas» se podrá indicar ninguna, una o las dos, iguales o distintas. Cada fecha deberá existir y ser estrictamente posterior a la aplicación, aunque ya haya pasado. Al cambiar la fecha de aplicación se comprobarán todas. Si alguna es inválida, señalará el campo afectado e impedirá guardar. |
| **RF-09** | Alta confirmada | **Cuando** la persona elija «Registrar desparasitación», **Kora deberá** abrir el alta para esa mascota. Antes de guardar validará RF-04 a RF-08, comprobará coincidencias según RF-14 y ofrecerá las previsiones compatibles según RF-16. Solo tras confirmar el guardado volverá al historial con una única entrada nueva. |
| **RF-10** | Orden del historial | **Cuando** haya aplicaciones, **Kora deberá** mostrarlas en un historial conjunto de la más reciente a la más antigua. A igual fecha aparecerá primero la última registrada. Editar conservará el orden de registro. «Ambas» aparecerá una sola vez y contará para la última aplicación de cada cobertura. Cada entrada mostrará tipo, fecha, producto o «Desconocido» y las fechas previstas con su cobertura y «Completada» cuando corresponda. Se mantendrá «Registrar desparasitación». |
| **RF-11** | Detalle | **Cuando** se abra una aplicación, **Kora deberá** mostrar mascota, tipo, fecha real, producto o «Desconocido» y observaciones. Para cada cobertura mostrará su próxima fecha y, si se completó, distinguirá la fecha prevista de la fecha real de cumplimiento. Indicará «Sin especificar» para las observaciones o fechas opcionales ausentes. Ofrecerá «Editar» y «Eliminar desparasitación». |
| **RF-12** | Edición | **Cuando** la persona elija «Editar», **Kora deberá** presentar los valores guardados y aplicar RF-04 a RF-08, RF-14, RF-17 y RF-19. Tras guardar, actualizará el detalle, el historial y las previsiones de esa mascota sin crear otra entrada. Editar por sí solo nunca completará una previsión. |
| **RF-13** | Eliminación confirmada | **Cuando** se elija «Eliminar desparasitación», **Kora deberá** comprobar RF-19, identificar mascota, tipo, fecha, producto y ordinales aplicables, explicar los efectos de RF-17 por cobertura y ofrecer «Cancelar» o «Eliminar». Cancelar o volver conservará el detalle. Tras confirmar y eliminar, retirará la aplicación completa con todas sus previsiones y volverá al historial o a la ficha según el origen. Para retirar solo una cobertura de «Ambas» se usará «Editar». |
| **RF-14** | Posible duplicado | **Si** otra aplicación de la misma mascota y fecha comparte al menos una cobertura y coincide el producto según la matriz siguiente, **Kora deberá** ofrecer «Revisar» o «Guardar de todas formas». En edición excluirá el propio registro. Revisar conservará el formulario. Continuar permitirá mantener entradas independientes. Cuando varias entradas coincidan en tipo exacto, fecha y producto según RF-14, mostrará y anunciará su posición en ese grupo según el orden del historial, incluso al eliminar. |
| **RF-15** | Próximas desparasitaciones | **Cuando** se abra la ficha, **Kora deberá** mostrar en «Próximas desparasitaciones» una entrada por previsión sin completar de esa mascota, incluidas las pasadas, de la más antigua a la más futura. A igual fecha seguirá el orden del historial. Incluso si comparten fecha y origen, «Interna» y «Externa» se mostrarán y anunciarán por separado. Cada entrada identificará cobertura, fecha prevista y producto o «Desconocido» y abrirá el detalle de origen. Solo si una consulta completa confirma que no quedan previsiones mostrará «No hay próximas desparasitaciones sin completar». |
| **RF-16** | Cumplimiento manual | **Cuando** se registre una nueva aplicación, **Kora deberá** ofrecer por cada cobertura las previsiones sin completar de esa cobertura y mascota procedentes de aplicaciones anteriores, aunque el producto cambie o se desconozca. Identificará las opciones por cobertura, fechas de aplicación y previsión, producto y ordinal si corresponde. Se podrá elegir una o ninguna por cobertura. Solo tras la elección expresa y el guardado correcto marcará cada previsión elegida como «Completada» y conservará su fecha prevista. |
| **RF-17** | Continuidad de previsiones | **Si** una edición o eliminación retira una cobertura o afecta a un vínculo de cumplimiento, **Kora deberá** explicar sus efectos por cobertura y pedir confirmación antes de aplicar las reglas de continuidad siguientes. Cancelar conservará los registros y vínculos anteriores. Si no se puede determinar algún efecto, se aplicará RF-19. |
| **RF-18** | Salida y descarte | **Si** la persona vuelve con cambios pendientes, **Kora deberá** ofrecer «Seguir editando» o «Descartar cambios». Sin cambios o al descartar, volverá del alta al historial y de la edición al detalle guardado. Cerrar una pregunta de coincidencia, cumplimiento o desvinculación recuperará el formulario intacto. Mientras guarda o elimina, mantendrá la pantalla hasta conocer el resultado. |
| **RF-19** | Consulta incompleta o fallida | **Si** hay entradas legibles junto con entradas o vínculos ilegibles, **Kora deberá** conservarlas, advertir «Historial incompleto» en el historial y en «Próximas desparasitaciones» y explicar que solo puede comprobar coincidencias y previsiones legibles. Permitirá altas y cambios verificables. Si un vínculo ilegible impide determinar el efecto de una operación, bloqueará solo esa operación y explicará el motivo. **Si** falla toda la consulta o ninguna entrada es legible, bloqueará los cambios en ese historial. En ambos casos identificará la información afectada, ofrecerá «Reintentar» y permitirá volver. |
| **RF-20** | Fallo al modificar datos | **Si** falla un alta, edición o eliminación, **Kora deberá** identificar la operación fallida, mantener la última versión confirmada del historial y las previsiones y permitir reintentar. En alta y edición conservará los valores introducidos, también ante errores de validación. Para reintentar una eliminación volverá a pedir confirmación. |

### Coincidencias de cobertura y producto (RF-14)

Para la misma mascota y fecha, dos nombres de producto coinciden si son iguales al ignorar mayúsculas, minúsculas y espacios exteriores. También coinciden dos productos declarados desconocidos. Si los nombres difieren o solo uno es desconocido, no se advierte de duplicidad.

Cuando el producto coincide, la siguiente matriz indica si se debe advertir. El resultado es el mismo en ambos sentidos.

| Tipo existente | Nueva «Interna» | Nueva «Externa» | Nueva «Ambas» |
|---|---|---|---|
| Interna | Sí | No | Sí |
| Externa | No | Sí | Sí |
| Ambas | Sí | Sí | Sí |

### Continuidad por cobertura (RF-16 y RF-17)

- La aplicación que confirma el cumplimiento debe ser posterior a la aplicación de origen. Puede realizarse antes, el mismo día o después de la fecha prevista. Ni la coincidencia de fechas ni el paso del tiempo completan una previsión.
- Cada cobertura puede cumplir una previsión anterior y tener su propia próxima fecha. Confirmar una previsión retira solo esa entrada de la ficha. La otra cobertura conserva su estado, aunque ambas tengan la misma fecha.
- Al retirar una cobertura se eliminan sus propias previsiones. Si esa cobertura había cumplido una previsión anterior, la fecha anterior vuelve a la ficha. Si otra aplicación había cumplido la previsión retirada, se conserva esa aplicación real. Eliminar el registro completo aplica estas reglas a todas sus coberturas.
- Si una edición iguala o invierte el orden de las aplicaciones o cambia o quita una fecha prevista ya completada, se desvincularán solo las relaciones afectadas tras la confirmación. Ambas aplicaciones permanecerán en el historial y cada previsión desvinculada volverá a la ficha si conserva una fecha y su cobertura.
- Cambiar únicamente las observaciones o el producto, incluso al declararlo desconocido, conservará los vínculos. Añadir una cobertura tampoco alterará los vínculos existentes.
- Si se desconoce el efecto de un cambio por un vínculo ilegible, se permitirá corregir las observaciones y gestionar la cobertura independiente. No se dará por completada ni pendiente una previsión cuyo estado no se pueda verificar. [RF-19]

## Requisitos no funcionales

- **RNF-01 · Autonomía y persistencia.** En modo avión se podrán consultar, registrar, editar y eliminar aplicaciones y confirmar previsiones. Tras cerrar por completo y reabrir Kora sin conexión, se recuperarán los cambios confirmados, incluidas las eliminaciones y las relaciones de cumplimiento. Al cambiar de zona horaria, las fechas anotadas conservarán su día, mes y año.
- **RNF-02 · Rendimiento y respuesta.** Mientras una operación esté pendiente, se mostrará «Cargando…», «Guardando…» o «Eliminando…» según corresponda. Las pulsaciones repetidas durante la espera producirán un único resultado. Al finalizar, el cambio o el error será visible sin reabrir el historial ni actualizarlo manualmente.
- **RNF-03 · Accesibilidad.** Con TalkBack en Android se podrán completar los siete flujos, distinguir los tipos, las fechas reales y previstas, los estados de cumplimiento y los ordinales de mascotas y aplicaciones. TalkBack anunciará cada previsión por separado, incluso si comparte fecha y aplicación con otra, e identificará la selección «Desconozco el producto». Se anunciarán los campos obligatorios, errores, coincidencias y consecuencias de las confirmaciones. Con texto al máximo se podrán leer los mensajes y alcanzar todas las acciones, mediante desplazamiento si hace falta. Los objetivos táctiles medirán al menos 48 × 48 unidades lógicas.
- **RNF-04 · Idioma y coherencia visual.** Todos los textos, errores y anuncios accesibles estarán en español incluso si el dispositivo está en otro idioma. Se respetará la apariencia elegida en SPEC-001. Los tipos, estados, errores y selecciones se distinguirán mediante señales adicionales al color.
- **RNF-05 · Integridad y aislamiento.** Cada aplicación pertenecerá únicamente a la mascota elegida, aunque se cambie su nombre o coincida con el de otra. Tras una interrupción se recuperará la versión anterior o la nueva completa, sin duplicados accidentales. La aplicación y todos sus efectos sobre las previsiones se recuperarán juntos. Cada cobertura conservará sus vínculos independientes. Ninguna operación sobrescribirá entradas o vínculos ilegibles ni alterará las vacunas u otras mascotas.
- **RNF-06 · Android-First.** La compilación, ejecución y validación móvil visual y funcional se realizarán exclusivamente en Android, en emulador o dispositivo físico. Se mantendrá la compatibilidad compartida con Android e iOS. La configuración nativa exclusiva de Apple y toda validación en iOS se difieren a la estabilización previa a Release v1.0.

## Casos límite

| Escenario | Resultado observable |
|---|---|
| Ficha existente con vacunas y sin desparasitaciones | Se conservan la ficha, la apariencia y «Próximas dosis». Solo tras la consulta completa se muestran los estados vacíos de desparasitaciones y se ofrece registrar la primera aplicación en el historial. |
| Dos mascotas se llaman «Luna» y son de la misma especie | Desde ambos accesos se identifica a «Luna, Gato, 2 de 2». Registrar una aplicación para ella deja intacto el historial de la primera. |
| Dos aplicaciones distintas, una interna y otra externa, el mismo día con el mismo producto | Se conservan las dos entradas sin advertencia entre ellas. La última registrada aparece primero. Una nueva aplicación «Ambas» con esos datos genera una advertencia por las dos coincidencias. |
| Una aplicación «Ambas» es la más reciente | El historial muestra una sola entrada que cuenta como última interna y última externa. Si se registra después una interna, la combinada sigue siendo la última externa. |
| Producto vacío, de solo espacios o declarado desconocido | El campo vacío o de solo espacios impide guardar salvo que se seleccione «Desconozco el producto». La selección excluye un nombre simultáneo y el detalle muestra «Desconocido». |
| Límites de texto | Se admiten de 1 a 80 caracteres visibles para el nombre y hasta 500 para las observaciones. Con 81 o 501 se conserva el texto para corregirlo. |
| Falta el tipo al intentar guardar | Se identifica el campo obligatorio y se conservan la fecha y el resto de los datos introducidos. |
| Aplicación de hoy o de mañana | Se admite hoy si cumple el límite de nacimiento. Se rechaza mañana y se conserva el formulario. |
| Nacimiento desconocido o corregido después del alta | Sin nacimiento se admite una fecha histórica existente. Con nacimiento conocido se admite ese día y se rechaza el anterior. Corregir el nacimiento conserva las aplicaciones anteriores. |
| «Ambas» con una próxima fecha válida y otra igual o anterior a la aplicación | Se identifica la cobertura con fecha inválida, se conservan los dos valores y se impide guardar. Se vuelve a comprobar cada fecha al cambiar la de aplicación. |
| Aplicación el 31 de diciembre y previsión el 1 de enero siguiente | Se admite el cambio de año y ambas fechas se conservan al cambiar de zona horaria. El 29 de febrero solo se admite en un año bisiesto. |
| Mismo tipo y fecha con «Producto A» y « PRODUCTO A » o con dos productos declarados desconocidos | Para la misma mascota se advierte la coincidencia. «Revisar» conserva el borrador. Si se guardan ambas entradas se distinguen por ordinal. En edición se excluye la propia entrada. |
| Coberturas coincidentes con productos distintos o solo uno desconocido | No se advierte de duplicidad. El producto tampoco impide confirmar manualmente una previsión compatible de una aplicación anterior. |
| Hay una previsión interna y se registra una aplicación externa | La previsión interna permanece en la ficha y no se ofrece como opción de cumplimiento para la externa. |
| Dos previsiones internas y una nueva aplicación interna con otro producto | La persona puede elegir una o ninguna. Solo la elegida sale de la ficha tras guardar. El detalle conserva la fecha prevista y la real aunque sean distintas. |
| Hay previsiones de ayer, hoy y mañana y una aplicación sin próxima fecha | La ficha muestra solo las tres fechas, en ese orden. El paso del tiempo no completa ninguna. |
| Una aplicación «Ambas» con dos previsiones para el mismo día | La ficha y TalkBack presentan dos entradas independientes. Cada una abre el mismo detalle y permite volver a la ficha. Tras confirmar solo la interna, queda la externa. |
| Un alta «Ambas» cumple una previsión interna y una externa de orígenes distintos | Se guardan una sola aplicación y ambos cumplimientos. Cada origen conserva su fecha prevista y muestra la misma fecha real. La nueva aplicación admite próximas fechas distintas. |
| Se cambia «Ambas» a «Interna» en una aplicación con vínculos y próximas fechas por las dos coberturas | Cancelar conserva todo. Confirmar retira la previsión externa propia y recupera la externa anterior que se había cumplido. La cobertura interna conserva su historial y sus vínculos válidos. |
| Se elimina una aplicación combinada que cumplió dos previsiones y originó otras dos | Se explican los efectos de ambas coberturas. Al confirmar, reaparecen una sola vez las dos previsiones anteriores, desaparecen las propias y se conservan las demás aplicaciones reales. |
| Se elimina la última aplicación del historial | El historial y «Próximas desparasitaciones» muestran sus respectivos estados vacíos tras confirmar el resultado. |
| Una entrada resulta ilegible y hay otras legibles | Se anuncia que falta información, se conserva la entrada afectada y se permiten altas y cambios verificables. Se ofrece reintentar. |
| Una aplicación «Ambas» tiene un vínculo externo ilegible | Se permite corregir las observaciones y gestionar la previsión interna. Se bloquea eliminar el registro o retirar la cobertura externa si no se puede comprobar el efecto. Se explica el motivo y se ofrece «Reintentar». |
| Falla la consulta completa o solo quedan entradas ilegibles | Se bloquean los cambios de ese historial y se ofrece reintentar. El resto de la ficha sigue accesible y el fallo no se presenta como ausencia de datos. |
| Se interrumpe el alta de una aplicación «Ambas» que confirma dos previsiones | Tras reabrir Kora aparecen juntos la nueva aplicación y los dos cumplimientos, o se conserva la versión anterior con ambas previsiones sin completar. |
| Falla un cambio que afectaba a una previsión | La relación anterior se conserva. En alta o edición se recupera el borrador. Si falló una eliminación, reintentar exige confirmarla nuevamente. |

## Fuera de alcance

- Cálculo de dosis, cantidades, frecuencias o próximas fechas. Selección automática de productos, recomendaciones clínicas e inferencias sobre eficacia, vigencia o protección.
- Notificaciones locales, permisos para avisos, recordatorios automáticos, calendario global y programación de citas independientes de una aplicación.
- Historial sanitario unificado, gestión de medicamentos, tratamientos activos y baños. Cambios en la gestión de perfiles o vacunas ajenos a los accesos y la información de desparasitaciones descritos aquí.
- Catálogos de productos, inventario, control de existencias, filtros por tipo y campos específicos de cantidad y vía de administración.
- Cuentas, sincronización y respaldo remoto.
- Configuración nativa exclusiva de Apple y toda validación de iOS hasta la estabilización previa a Release v1.0.

## Criterios de finalización

Estos criterios se verificarán en host y, para la aceptación móvil, exclusivamente en Android conforme a RNF-06.

1. En modo avión se completan el alta, la consulta, la edición y la eliminación de los tres tipos desde los dos accesos. Se verifica el regreso al origen, el descarte y el estado vacío tras eliminar la última aplicación. [RF-01] [RF-03] [RF-09 a RF-13] [RF-18] [RNF-01]
2. Se distinguen mascotas homónimas y aplicaciones coincidentes. Al cerrar y reabrir Kora se conservan los cambios confirmados de cada mascota, sin alterar las demás. [RF-02] [RF-10] [RF-14] [RNF-01] [RNF-05]
3. Se verifican la selección de tipo, las dos alternativas de identificación del producto, los límites de texto, el nacimiento conocido y desconocido, las fechas inexistentes y los cambios de año y zona horaria. Se comprueba la matriz de coincidencias en alta y edición con nombres equivalentes, distintos y productos desconocidos. [RF-04 a RF-08] [RF-14] [RNF-01]
4. Se verifica que «Ambas» cuenta para las dos coberturas en una sola entrada. Se comprueban cero, una y dos próximas fechas, incluidas fechas iguales y pasadas, y el cumplimiento de ninguna, una o dos previsiones aunque cambie el producto. Se distinguen las fechas previstas de las reales y se verifica el efecto por cobertura de cancelar o confirmar una edición o eliminación. [RF-08 a RF-13] [RF-15 a RF-18] [RNF-05]
5. Se distinguen espera, vacío, fallo parcial y fallo total. Con un vínculo ilegible se comprueba que solo se bloquean los cambios de efecto incierto y que se puede gestionar la otra cobertura. Las pulsaciones repetidas, las interrupciones y los reintentos conservan el último resultado íntegro sin altas duplicadas ni pérdida de entradas ilegibles. [RF-03] [RF-09] [RF-12] [RF-13] [RF-16] [RF-17] [RF-19] [RF-20] [RNF-02] [RNF-05]
6. Se recorren los siete flujos con TalkBack y texto al máximo en Android, en claro y oscuro y con el dispositivo en otro idioma. Se recorren por separado dos previsiones de igual fecha y origen, con regreso a la ficha. Se reconocen tipos, fechas, errores y confirmaciones sin depender del color. [RNF-03] [RNF-04] [RNF-06]
7. Se conservan el inicio sin conexión y la apariencia de SPEC-001, el registro y la consulta de perfiles de SPEC-002 y el historial de vacunas y «Próximas dosis» de SPEC-003, incluso si falla la consulta de desparasitaciones. [RF-01] [RF-15] [RF-19] [RNF-04] [RNF-05]

## Dudas abiertas

Ninguna.

## Clarificaciones

| Pregunta resuelta | Decisión acordada |
|---|---|
| ¿Cómo se registra una aplicación que cubre parásitos internos y externos? | «Ambas» es una sola entrada con una fecha real y cuenta para la última aplicación de cada cobertura. [RF-04] [RF-10] [RNF-03] |
| ¿Cómo se gestionan las fechas y los cumplimientos de «Ambas»? | Se admite una próxima fecha opcional y el cumplimiento de hasta una previsión anterior por cobertura, de forma independiente. [RF-08] [RF-15 a RF-17] [RNF-05] |
| ¿Qué se exige si se desconoce el producto? | Es obligatorio escribir un nombre de 1 a 80 caracteres visibles o seleccionar «Desconozco el producto». Las observaciones son opcionales y admiten hasta 500 caracteres visibles. [RF-05] [RF-07] [RF-09] [RF-11] [RF-14] |
| ¿Cuándo se advierte de un posible duplicado? | Misma mascota y fecha, al menos una cobertura común y nombres de producto coincidentes o ambos declarados desconocidos. Se permite revisar o conservar las entradas. [RF-04] [RF-09] [RF-12] [RF-14] [RNF-03] |
| ¿Puede cumplirse una previsión si cambia el producto o se desconoce? | Sí, mediante confirmación manual para la misma mascota y cobertura. Corregir solo el producto conserva el vínculo. [RF-12] [RF-16] [RF-17] |
| ¿Qué cambios se permiten si un vínculo es ilegible? | Solo se bloquean las operaciones cuyo efecto se desconoce. Se permiten las correcciones de observaciones y los cambios independientes, se explica el bloqueo y se ofrece reintentar. [RF-12] [RF-13] [RF-16] [RF-17] [RF-19] [RNF-05] |
| ¿Cómo se muestran dos previsiones de igual fecha y origen en la ficha? | «Interna» y «Externa» aparecen y se anuncian por separado con TalkBack. Ambas abren el mismo detalle y permiten volver a la ficha. Al completar una, solo queda la otra. [RF-01] [RF-15] [RF-16] [RNF-03] |
