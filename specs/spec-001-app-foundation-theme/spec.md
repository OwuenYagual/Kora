# SPEC-001 · Inicio, navegación y apariencia de Kora

**Estado:** APPROVED

## Contexto y objetivo

Quien instala Kora debe poder abrirla en modo avión, orientarse y guardar su preferencia de apariencia desde el primer uso. Esta entrega establece la experiencia común de la aplicación antes de incorporar el registro de mascotas y sus cuidados.

## Usuarios

Personas que usarán Kora para llevar el control sanitario y de higiene de sus mascotas, incluidas quienes la abren por primera vez sin conexión o necesitan una apariencia distinta de la de su dispositivo.

## Historias de usuario

- Como persona que acaba de instalar Kora, quiero llegar directamente a Inicio y entender por qué todavía no veo mascotas.
- Como persona que usa Kora sin conexión, quiero cambiar la apariencia y encontrar mi elección la próxima vez que abra la aplicación.
- Si Kora no puede acceder a mis datos, quiero entender qué ocurrió y poder reintentar sin arriesgar la información guardada.

## Requisitos funcionales

| ID | Requisito | Criterio de aceptación en notación EARS |
|---|---|---|
| RF-01 | Entrada directa | **Cuando** la persona abra Kora y el almacenamiento local esté disponible, **Kora deberá** mostrar Inicio como primera pantalla, incluso en el primer uso en modo avión, sin exigir bienvenida, cuenta ni conexión. |
| RF-02 | Inicio vacío | **Mientras** no haya mascotas registradas, **Kora deberá** mostrar en Inicio «Aún no tienes mascotas registradas», sin datos de ejemplo ni acciones de registro que todavía no estén disponibles. |
| RF-03 | Navegación principal | **Mientras** la persona esté en Inicio o Ajustes, **Kora deberá** mostrar una barra inferior con ambos destinos e indicar cuál está activo. **Cuando** la persona seleccione un destino, **Kora deberá** mostrar la sección correspondiente. |
| RF-04 | Tema del sistema | **Cuando** la persona abra Kora por primera vez, **Kora deberá** usar la opción «Sistema». **Mientras** esa opción esté seleccionada, **Kora deberá** reflejar los cambios entre claro y oscuro del dispositivo, incluso con la aplicación abierta. |
| RF-05 | Elección y persistencia | **Cuando** la persona seleccione «Sistema», «Claro» u «Oscuro» en Ajustes, **Kora deberá** aplicar la elección de inmediato y guardarla en el dispositivo. **Cuando** vuelva a abrir Kora, incluso sin conexión, **Kora deberá** recuperar esa elección. |
| RF-06 | Fallo de almacenamiento al arrancar | **Si** Kora no puede abrir el almacenamiento local, **Kora deberá** mostrar «No se pudo acceder a los datos de este dispositivo» y la acción «Reintentar» antes de permitir el acceso a Inicio o Ajustes. |
| RF-07 | Recuperación | **Cuando** la persona pulse «Reintentar», **Kora deberá** volver a intentar el acceso conservando los datos existentes. **Si** el acceso se recupera, **Kora deberá** abrir Inicio con la preferencia guardada. **Si** el fallo persiste, **Kora deberá** mantener el aviso y permitir otro intento. |

## Requisitos no funcionales

- **Idioma.** Todo texto que Kora presente, incluidos los errores, las opciones de apariencia y las etiquetas de accesibilidad, deberá estar en español aunque el dispositivo use otro idioma.
- **Coherencia visual.** En cada tema, Inicio, Ajustes y el aviso de error deberán compartir una paleta y una jerarquía tipográfica. Los títulos, textos de apoyo, acciones y controles de selección deberán conservar el mismo tratamiento cuando cumplan la misma función. Los colores y las familias tipográficas concretas se definirán durante el diseño.
- **Legibilidad.** En claro y oscuro, la sección activa y el tema seleccionado deberán poder identificarse mediante una señal adicional al color. Al aumentar el tamaño del texto desde el dispositivo, las etiquetas y la acción «Reintentar» deberán seguir siendo legibles y utilizables.
- **Autonomía local.** El acceso a Inicio y Ajustes, el guardado de la apariencia y el reintento de acceso a los datos deberán funcionar en modo avión desde la primera apertura.

## Casos límite

- **Primera apertura en modo avión y con el dispositivo en oscuro.** Kora muestra Inicio en oscuro, con el mensaje de estado vacío y los dos destinos disponibles.
- **Tema explícito distinto del sistema.** Si la persona eligió «Claro» y el dispositivo cambia a oscuro, Kora permanece en claro, incluso al cerrar y volver a abrir. Al volver a «Sistema», adopta la apariencia vigente del dispositivo.
- **Fallo local después de un uso previo.** Si existe una preferencia guardada y falla el acceso, Kora muestra el error. Un segundo intento fallido permite volver a reintentar. Al recuperar el acceso, Kora respeta la selección anterior.

## Fuera de alcance

Registro y edición de mascotas, vacunas, medicamentos, tratamientos, desparasitaciones, baños y calendarios. También quedan fuera las cuentas, la sincronización, el respaldo remoto, las notificaciones, sus permisos y un indicador permanente del estado del almacenamiento.

## Criterios de finalización

1. En una instalación nueva y en modo avión, la persona llega directamente a Inicio, entiende el estado vacío y puede alternar entre Inicio y Ajustes.
2. Las tres opciones de apariencia cumplen RF-04 y RF-05. La elección persiste tras cerrar y volver a abrir Kora sin conexión.
3. Se comprueban un fallo de acceso, un reintento fallido y una recuperación posterior con una preferencia previamente guardada.
4. Se revisan Inicio, Ajustes y el error en claro y oscuro, con texto ampliado y con el dispositivo configurado en otro idioma. Los textos siguen en español y los controles se pueden identificar y usar.

## Dudas abiertas

Ninguna `[NECESITA ACLARACIÓN]`. La elección concreta de paleta y tipografía queda reservada para la etapa de diseño.
