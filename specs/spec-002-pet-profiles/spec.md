# SPEC-002 · Perfiles de mascotas

**Estado:** APPROVED

## Contexto y objetivo

SPEC-001 permite abrir Kora sin conexión, entrar a Inicio y elegir la apariencia. SPEC-002 permite registrar mascotas, reconocerlas en Inicio y mantener sus fichas al día desde el dispositivo, incluso en modo avión.

Esta entrega modifica el estado vacío de RF-02 de SPEC-001. Cuando Inicio confirme que hay cero mascotas, conservará «Aún no tienes mascotas registradas» y ofrecerá «Registrar mascota» como única acción del bloque. Ajustes seguirá disponible en la barra inferior. La espera y el fallo de consulta conservarán sus comportamientos diferenciados.

## Usuarios

Personas que cuidan de una o varias mascotas y quieren identificarlas por su nombre, especie y, si lo desean, una fotografía. Pueden registrar una mascota aunque desconozcan su raza, sexo o fecha de nacimiento.

## Historias de usuario

- Como persona que abre Kora por primera vez, quiero registrar a mi mascota con su nombre y especie y verla en Inicio al terminar.
- Como persona que cuida de varias mascotas, quiero consultar sus fichas por separado, y reconocer con el lector de pantalla cuál elijo cuando dos comparten nombre y especie.
- Como persona que quiere reconocer a su mascota, quiero tomarle una foto o elegir una del dispositivo y poder cambiarla o quitarla más adelante.
- Como persona que corrige un dato, quiero saber si el cambio se guardó y poder reintentar sin volver a completar la ficha.

## Requisitos funcionales

| ID | Requisito | Criterios de aceptación en notación EARS |
|---|---|---|
| **RF-01** | Inicio vacío | **Cuando** una consulta confirme cero mascotas, **Kora deberá** mostrar «Aún no tienes mascotas registradas» y «Registrar mascota». **Cuando** la persona pulse esa acción, **deberá** abrir una ficha nueva. **Mientras** la consulta siga pendiente, **deberá** mostrar la espera. **Si** falla, se aplicará RF-12. |
| **RF-02** | Identificación | **Cuando** la persona registre o edite una mascota, **Kora deberá** exigir un nombre y una especie. Ofrecerá «Perro», «Gato» y «Otra». **Si** elige «Otra», **deberá** pedirle que escriba la especie. Tras quitar los espacios de los extremos, el nombre y la especie libre deberán tener entre 1 y 80 caracteres visibles cada uno. **Si** un valor incumple estos límites, **deberá** identificar el campo y conservar todo el texto introducido para corregirlo. |
| **RF-03** | Datos descriptivos | **Cuando** la persona complete una ficha, **Kora deberá** permitirle indicar raza, sexo y fecha de nacimiento, o dejar cada dato sin especificar. Para la raza admitirá hasta 80 caracteres visibles tras quitar los espacios de los extremos. **Si** se supera el límite, **deberá** identificar el campo y conservar el texto completo para corregirlo. Para el sexo ofrecerá «Macho», «Hembra» y «Sin especificar». **Si** introduce una fecha inexistente o posterior al día local vigente, **deberá** señalar el campo y permitir corregirlo antes de guardar. |
| **RF-04** | Añadir una foto | **Cuando** la persona elija añadir una foto, **Kora deberá** ofrecer tomarla con la cámara o elegir una imagen del dispositivo. **Cuando** obtenga la imagen, **deberá** mostrar su vista previa en el formulario antes del guardado. **Una vez confirmado** el guardado, la foto deberá seguir disponible aunque la persona borre el original de la galería. |
| **RF-05** | Cambiar o quitar la foto | **Cuando** el perfil tenga una foto, **Kora deberá** permitir reemplazarla mediante la cámara o el selector de imágenes, o quitarla. El cambio quedará pendiente hasta que se confirme el guardado de la ficha. Quitar o reemplazar la foto en Kora afectará únicamente al perfil. |
| **RF-06** | Confirmación del alta | **Cuando** la persona guarde una ficha válida, **Kora deberá** mantener el formulario visible e indicar «Guardando…» hasta conocer el resultado. **Cuando** se confirme el guardado, **deberá** volver a Inicio y mostrar una sola entrada nueva, incluso si se pulsó guardar varias veces durante la espera. |
| **RF-07** | Lista de mascotas | **Cuando** haya mascotas registradas, **Kora deberá** mostrar en Inicio una entrada por mascota con su nombre, especie y foto si existe, y mantener disponible «Registrar mascota». Ordenará las entradas alfabéticamente por nombre. **Si** varias mascotas comparten nombre, **deberá** mostrarlas en entradas independientes, de la primera registrada a la última. **Si** coinciden nombre y especie, cada entrada deberá mostrar y anunciar su posición en el grupo, por ejemplo «Luna, Gato, 1 de 2». El ordinal pertenece a la lista y el nombre guardado conserva su valor. |
| **RF-08** | Consulta de una ficha | **Cuando** la persona abra una entrada, **Kora deberá** mostrar los datos guardados de esa mascota y ofrecer la acción de editarla. La ficha se abrirá sin barra inferior y permitirá volver a Inicio. Los datos desconocidos se presentarán sin atribuirle valores que la persona no haya indicado. |
| **RF-09** | Edición | **Cuando** la persona abra la edición, **Kora deberá** presentar los valores guardados. **Mientras** se guarden los cambios, **deberá** mantener el formulario visible con «Guardando…». **Cuando** se confirme el guardado, **deberá** mostrar la ficha actualizada y reflejar en Inicio los cambios de nombre, especie o foto. Las demás fichas conservarán sus datos. |
| **RF-10** | Salida con cambios pendientes | El formulario se abrirá sin barra inferior. **Si** la persona usa el botón o gesto de volver y hay cambios pendientes de enviar, **Kora deberá** ofrecer «Seguir editando» o «Descartar cambios», incluida la foto. **Cuando** vuelva sin cambios o confirme el descarte, **deberá** regresar desde el alta a Inicio y desde la edición a la ficha guardada. **Mientras** haya un guardado en curso, **deberá** permanecer en el formulario hasta conocer el resultado. |
| **RF-11** | Fallo de guardado | **Si** falla un alta o una edición, **Kora deberá** explicar el fallo, conservar los valores y la foto pendientes en el formulario y permitir reintentar. La lista y las fichas seguirán mostrando la última información confirmada. |
| **RF-12** | Fallo de consulta | **Si** falla la consulta de la lista o de una ficha, **Kora deberá** identificar qué información no pudo abrir y ofrecer «Reintentar». **Si** solo algunas fichas son ilegibles, Inicio deberá mostrar las legibles y el aviso con «Reintentar», conservando los datos afectados. **Si** todas son ilegibles, deberá mantener el aviso y reservar el mensaje vacío para una consulta que confirme cero registros. Ajustes seguirá accesible desde Inicio. Un fallo al abrir una ficha permitirá volver a Inicio. |

## Requisitos no funcionales

- **RNF-01 · Autonomía y persistencia.** **Cuando** el dispositivo esté en modo avión, **Kora deberá** permitir registrar, consultar y editar mascotas, incluida una foto tomada con la cámara o disponible en el dispositivo. **Cuando** se cierre por completo y vuelva a abrir, **deberá** recuperar los últimos datos y la foto confirmados de cada ficha, incluso si el original ya no está en la galería.
- **RNF-02 · Respuesta durante operaciones pendientes.** **Mientras** una lectura o un guardado siga pendiente, **Kora deberá** mostrar el estado correspondiente. Durante el guardado se mantendrá el formulario visible y las pulsaciones sucesivas sobre guardar producirán un único resultado.
- **RNF-03 · Accesibilidad.** **Cuando** la persona use TalkBack en Android o VoiceOver en iOS (verificación diferida a Release v1.0), **deberá** poder identificar cada campo, su obligatoriedad, los errores, la presencia de una foto, el ordinal visible de las mascotas con el mismo nombre y especie y las acciones disponibles. Con texto al máximo se podrán leer los mensajes y alcanzar todos los controles, mediante desplazamiento cuando sea necesario. Los objetivos táctiles medirán al menos 48 × 48 unidades lógicas.
- **RNF-04 · Idioma y coherencia visual.** **Cuando** Kora presente texto o anuncie un control, **deberá** hacerlo en español incluso con el dispositivo en otro idioma. Inicio, ficha y formulario respetarán la apariencia elegida en SPEC-001. Los errores se identificarán mediante texto y las selecciones tendrán una señal adicional al color.

## Casos límite

| Escenario | Resultado observable |
|---|---|
| Registro con nombre y especie como únicos datos | El alta finaliza y la mascota aparece en Inicio. |
| Se selecciona «Otra» y se deja su descripción en blanco | El formulario señala la especie pendiente y conserva los demás valores. |
| Se cancela la cámara o el selector, se deniega el acceso o la imagen resulta ilegible | El formulario conserva sus datos y la foto previa. Ante una denegación o un fallo, Kora explica lo ocurrido y permite continuar sin cambiar la foto. |
| Se registran, en este orden, una gata llamada Luna, un perro llamado Bruno y otra gata llamada Luna | Inicio muestra primero a Bruno, después «Luna, Gato, 1 de 2» y por último «Luna, Gato, 2 de 2». El lector de pantalla anuncia esos mismos ordinales. Abrir o editar una de las gatas afecta únicamente a la ficha elegida. |
| Se quita la foto y luego se descarta la edición | La ficha conserva la foto guardada. |
| Nombre, especie libre o raza tiene 81 caracteres visibles después de quitar espacios exteriores | El formulario identifica el campo y conserva los 81 caracteres. Al reducirlo a 80, el campo cumple el límite. |
| Se borra de la galería la foto guardada y se reabre Kora en modo avión | La misma foto sigue disponible en la ficha. |
| Solo una de dos fichas es legible | Inicio muestra esa mascota y un aviso con «Reintentar». Si la única ficha registrada es ilegible, muestra el aviso y mantiene Ajustes accesible. |
| Se pulsa volver mientras se guarda una edición | El formulario mantiene «Guardando…». Al confirmarse el cambio se abre la ficha. Si falla, la persona puede reintentar con los mismos datos y la misma foto. |
| El proceso se interrumpe durante un guardado | Al reabrir se recupera una versión completa y confirmada. Los campos y la foto pertenecen a la misma versión. Un alta aparece como máximo una vez. |
| Kora se actualiza desde SPEC-001 con una apariencia elegida | La preferencia se conserva. Inicio ofrece registrar la primera mascota cuando la consulta confirma que la lista está vacía. |

## Fuera de alcance

La eliminación, el archivo y la recuperación de perfiles. El historial sanitario o de higiene, las vacunas, la medicación, los avisos y los calendarios. Las cuentas, la sincronización y el respaldo remoto. Los álbumes de fotos, la edición de imágenes y la identificación automática de especie o raza.

## Criterios de finalización

Durante el desarrollo, estos criterios se verifican en host y, para la aceptación en dispositivo o emulador, únicamente en Android. La validación de iOS queda diferida a la estabilización previa a Release v1.0.

1. En modo avión se completa el recorrido desde Inicio vacío hasta registrar, consultar y editar una mascota. Al reabrir Kora se recuperan los cambios confirmados.
2. Se verifican el alta mínima, la especie «Otra», los datos inválidos y la independencia de dos fichas con el mismo nombre.
3. Se comprueban la captura, elección, sustitución y retirada de una foto, además de la cancelación y la denegación de acceso.
4. Se distinguen espera, vacío confirmado y fallo de consulta. Se comprueba que descartar, interrumpir o reintentar un guardado preserva la integridad de la ficha.
5. El recorrido es operable en claro y oscuro, con lector de pantalla, texto al máximo y el dispositivo configurado en otro idioma.

## Dudas abiertas

Ninguna.

## Clarificaciones

| Pregunta resuelta | Decisión acordada |
|---|---|
| ¿Qué longitud admiten los campos de texto? | Nombre, especie libre y raza admiten 80 caracteres visibles por campo tras quitar espacios exteriores. Si se exceden, se conserva la entrada para corregirla. |
| ¿Cómo se distinguen dos mascotas con el mismo nombre y especie? | Cada entrada muestra y anuncia su ordinal por orden de registro. |
| ¿Qué ocurre si se borra el original de la galería? | La foto guardada sigue disponible en el perfil y puede cambiarse o quitarse desde Kora. |
| ¿Qué ocurre si una ficha resulta ilegible? | Inicio conserva el acceso a las fichas legibles y ofrece reintentar las afectadas. El aviso también se muestra si la única ficha es ilegible. |
| ¿Cómo se sale de una ficha o un formulario? | Ambos se abren sin barra inferior. Volver desde un alta lleva a Inicio y desde una edición lleva a la ficha. Salir con cambios pendientes de enviar exige confirmar el descarte. |
| ¿Se puede salir durante el guardado? | Se espera en el formulario. El éxito lleva al destino previsto y el fallo conserva el borrador para reintentar. |
| ¿Qué plataforma determina el cierre actual? | Android con TalkBack. La integración nativa de fotos y la aceptación con VoiceOver en iOS quedan para la estabilización de Release v1.0. |
