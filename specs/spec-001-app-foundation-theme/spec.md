# SPEC-001 · Inicio, navegación y apariencia de Kora

**Estado:** APPROVED

## Contexto y objetivo

Quien instala Kora debe poder abrirla en modo avión, orientarse y guardar su preferencia de apariencia desde el primer uso. La persona debe poder distinguir tres situaciones: Kora está comprobando el acceso, Kora confirmó que no hay mascotas y Kora no pudo consultar la información.

## Usuarios

Personas que utilizarán Kora para llevar el control sanitario y de higiene de sus mascotas, incluidas quienes la abren por primera vez sin conexión, usan texto ampliado o prefieren una apariencia distinta de la del dispositivo.

## Historias de usuario

- Como persona que instala Kora, quiero entrar directamente a Inicio cuando pueda consultar y guardar mis datos, incluso en modo avión.
- Como persona que todavía no ha registrado mascotas, quiero reconocer el estado vacío y encontrar una acción disponible desde esa pantalla.
- Como persona que cambia la apariencia, quiero saber cuándo se guardó mi elección y encontrarla al volver a abrir Kora.
- Como persona que encuentra un fallo, quiero saber qué operación falló, qué puedo seguir usando y cómo reintentar sin perder mis datos.

## Requisitos funcionales

| ID | Requisito | Criterios de aceptación en notación EARS |
|---|---|---|
| **RF-01** | Entrada directa | **Cuando** Kora se abra y confirme que puede tanto consultar como guardar datos en el dispositivo, **deberá** mostrar Inicio como primera sección de navegación. **Si** se trata del primer uso en modo avión, **deberá** permitir la misma entrada sin exigir cuenta, conexión ni bienvenida. |
| **RF-02** | Inicio vacío | **Cuando** una consulta finalice y confirme que hay cero mascotas registradas, **Kora deberá** mostrar «Aún no tienes mascotas registradas» y el botón «Abrir Ajustes». **Cuando** la persona pulse ese botón, **Kora deberá** abrir Ajustes con la elección de apariencia disponible. |
| **RF-03** | Navegación principal | **Mientras** la persona esté en Inicio o Ajustes, **Kora deberá** mostrar ambos destinos en la barra inferior e identificar la sección activa mediante una señal adicional al color. **Cuando** la persona elija un destino, **Kora deberá** mostrar esa sección y actualizar la indicación de destino activo. |
| **RF-04** | Apariencia del sistema | **Cuando** Kora se abra sin una elección previa, **deberá** usar «Sistema». **Mientras** esté vigente «Sistema», **deberá** seguir los cambios de apariencia del dispositivo. **Cuando** la persona vuelva desde otra aplicación, **Kora deberá** mostrar la primera pantalla visible con la apariencia vigente y conservar la sección abierta. **Mientras** esté seleccionada una elección explícita, «Claro» u «Oscuro», **deberá** conservarla aunque cambie el dispositivo. |
| **RF-05** | Elección y guardado | **Cuando** la persona elija «Sistema», «Claro» u «Oscuro» en Ajustes, **Kora deberá** indicar que está guardando y mantener la apariencia anterior mientras espera. **Cuando** se confirme el guardado, **deberá** aplicar la elección e identificarla como seleccionada. Para «Sistema», usará la apariencia vigente en ese momento. **Cuando** la persona vuelva a abrir Kora, incluso en modo avión, **deberá** recuperar la elección guardada. |
| **RF-06** | Espera y fallo al arrancar | **Mientras** Kora comprueba el acceso local, **deberá** indicar «Abriendo los datos del dispositivo». **Si** confirma que no puede consultar los datos, **deberá** mostrar «No se pudo acceder a los datos de este dispositivo». **Si** puede consultarlos pero no guardar cambios, **deberá** mostrar «No se pueden guardar cambios en este dispositivo». **Si** transcurren 10 segundos desde el inicio del intento sin un resultado, **deberá** indicar «No se pudo confirmar el acceso a los datos a tiempo». En los tres casos, **deberá** ofrecer «Reintentar» y mantener bloqueada la entrada a Inicio y Ajustes. |
| **RF-07** | Reintento de acceso | **Cuando** la persona pulse «Reintentar» en el aviso de arranque, **Kora deberá** iniciar una sola espera de hasta 10 segundos. **Mientras** ese intento esté en curso, **deberá** impedir que otra pulsación inicie uno adicional. **Si** el fallo persiste o se vence el plazo, **deberá** volver a ofrecer «Reintentar». **Cuando** confirme el acceso, **deberá** abrir Inicio conservando los datos existentes y aplicar la preferencia guardada, «Sistema» si nunca hubo elección, o RF-09 si la preferencia resulta ilegible. |
| **RF-08** | Apariencia durante el arranque | **Mientras** se muestre la espera o el aviso de arranque y Kora desconozca la preferencia guardada, **deberá** seguir la apariencia actual del dispositivo, incluso si cambia con el aviso visible. |
| **RF-09** | Preferencia anterior ilegible | **Si** Kora puede consultar y guardar otros datos, pero no recuperar una preferencia de apariencia existente, **deberá** permitir la entrada usando «Sistema» y explicar en Ajustes que no pudo recuperar la elección. **Mientras** la persona no confirme una nueva elección, **deberá** conservar la preferencia anterior sin sobrescribirla. |
| **RF-10** | Fallo al guardar la apariencia | **Si** falla el guardado de una elección, **Kora deberá** mantener la apariencia anterior, identificar que el cambio no se guardó y ofrecer «Reintentar» en Ajustes. **Cuando** la persona reintente, **deberá** aplicar la elección solicitada solo si se confirma el guardado. |
| **RF-11** | Consulta de mascotas fallida | **Si** Kora ya permitió el acceso general pero Inicio no puede determinar si hay mascotas registradas, **deberá** indicar que no pudo consultarlas, ofrecer «Reintentar» y mantener Ajustes accesible. **Mientras** el resultado sea desconocido, **deberá** abstenerse de mostrar el mensaje de cero mascotas. **Cuando** un reintento confirme que hay cero, **deberá** mostrar el estado de RF-02. |

## Requisitos no funcionales

- **Idioma.** **Cuando** Kora presente texto o anuncie un control mediante una etiqueta de accesibilidad, **deberá** hacerlo en español, incluso si el dispositivo usa otro idioma. Esto incluye esperas, errores y reintentos.
- **Coherencia visual.** **Mientras** esté activo un mismo tema, **Kora deberá** usar el mismo tamaño y grosor para títulos de igual nivel, y el mismo color y forma para acciones de igual prioridad y estado. Los avisos de error podrán distinguirse de los mensajes informativos. La paleta y las familias tipográficas concretas se definirán en diseño.
- **Legibilidad y acceso.** **Cuando** la persona amplíe el texto hasta el máximo admitido por el dispositivo, **Kora deberá** permitir leer íntegros los mensajes y las etiquetas, identificar las selecciones y activar todos los controles de Inicio, Ajustes, esperas y avisos. Se admite desplazamiento vertical. La sección activa y el tema seleccionado deberán distinguirse mediante una señal adicional al color.
- **Autonomía local.** **Cuando** el dispositivo esté en modo avión, **Kora deberá** permitir desde la primera apertura las mismas operaciones de navegación, elección de apariencia, guardado y recuperación que con conexión, siempre que se cumplan sus condiciones de acceso local.

### Dependencias autorizadas

Para SPEC-001 quedan aprobadas las dependencias de ejecución de Flutter y Material 3 previstas en el plan, junto con `flutter_riverpod` para el estado, `drift` para SQLite, `path_provider` para localizar el directorio privado, y `flutter_localizations` e `intl` para los textos en español. [RF-01] [RF-03] [RF-05] [RF-06]

Se autoriza `material_ui` como dependencia directa para que `gen-l10n` utilice los delegados de localización vigentes de los controles Material.

Para desarrollo se aprueban `flutter_test` para pruebas, y `drift_dev` y `build_runner` para generar el acceso a datos. La localización se genera con `gen-l10n`, herramienta del SDK. Las versiones se fijarán en el archivo de bloqueo al configurar el manifiesto, de acuerdo con la sección 6 de [plan.md](plan.md).

## Casos límite

| Escenario | Resultado observable |
|---|---|
| Primera apertura en modo avión con el dispositivo en oscuro | La espera sigue el tema oscuro. Si se confirma el acceso y la consulta devuelve cero mascotas, aparece Inicio con el mensaje vacío y «Abrir Ajustes». |
| Primera apertura fallida, seguida de recuperación | Se muestra el aviso correspondiente. Al recuperarse el acceso, la persona entra a Inicio con «Sistema» aunque nunca haya guardado una preferencia. |
| Datos consultables en el arranque, pero sin posibilidad de guardar | El aviso identifica el fallo de guardado. Inicio y Ajustes permanecen bloqueados hasta que un intento confirme ambas operaciones. |
| Intento sin resultado durante 10 segundos y pulsaciones repetidas | Aparece el aviso de espera vencida. Al reintentar comienza una sola espera y las pulsaciones sucesivas no la reinician ni prolongan su plazo. |
| Cambio del tema del dispositivo mientras se muestra un error de arranque | El aviso adopta el nuevo tema. Si el acceso se recupera y había una elección explícita legible, Inicio usa esa elección. |
| Regreso a Ajustes después de un cambio del dispositivo en segundo plano | Con «Sistema», Ajustes aparece con el nuevo tema desde que vuelve a ser visible. Con «Claro» u «Oscuro», conserva la elección explícita. |
| Preferencia anterior ilegible con el resto de los datos disponibles | Se permite entrar con «Sistema». Ajustes explica lo ocurrido. Cerrar y abrir Kora sin elegir un tema no sustituye la preferencia anterior. |
| Fallo al cambiar de «Claro» a «Oscuro» | Ajustes permanece en claro y ofrece reintentar. Si el reintento tiene éxito, pasa a oscuro y conserva esa elección tras cerrar y abrir la aplicación. |
| Inicio no puede consultar las mascotas después de entrar | Inicio muestra el fallo y permite reintentar. Ajustes sigue accesible. El mensaje de cero mascotas aparece únicamente tras una consulta que confirme ese resultado. |

## Fuera de alcance

El registro y la edición de mascotas, vacunas, medicamentos, tratamientos, desparasitaciones, baños y calendarios. También quedan fuera las cuentas, la sincronización, el respaldo remoto, las notificaciones, sus permisos y un indicador permanente del estado del almacenamiento.

## Criterios de finalización

**Alcance de la validación.** Los criterios siguientes se verifican con pruebas en host y, para la compilación, ejecución y QA en dispositivo o emulador, exclusivamente en Android. La validación en iOS queda diferida a la estabilización previa a Release v1.0.

1. Cada requisito de RF-01 a RF-11 cuenta con una comprobación de su resultado observable. Se verifican por separado el acceso confirmado, el fallo confirmado y el vencimiento de los 10 segundos.
2. En una instalación nueva en modo avión se comprueba el recorrido completo desde el arranque hasta Inicio y, tras confirmar cero mascotas, desde «Abrir Ajustes» hasta la elección de apariencia.
3. Se verifican las tres opciones de apariencia, los cambios del dispositivo en primer y segundo plano, el fallo de guardado y la recuperación de la elección después de cerrar y abrir Kora.
4. Se ejecutan los casos límite de acceso, consulta y reintento. Se comprueba que una preferencia ilegible se conserva y que una consulta fallida nunca se presenta como cero mascotas.
5. Se comprueban Inicio, Ajustes, las esperas y los avisos en claro y oscuro, con el idioma del dispositivo distinto del español y con texto en tamaño normal y máximo. Se verifica que todos los mensajes se pueden leer íntegros y que cada acción se puede alcanzar y activar.
6. Cada regla de dominio introducida cuenta con una prueba de comportamiento y la suite completa pasa antes del cierre.

## Dudas abiertas

Ninguna.
