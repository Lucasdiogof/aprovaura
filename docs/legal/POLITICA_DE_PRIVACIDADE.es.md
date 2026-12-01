# Política de Privacidad — AprovaAura

Versión 2027-01-15.

> (Traducción del texto en portugués de Brasil. En caso de divergencia, prevalece el texto pt-BR.)

Esta Política explica qué datos trata AprovaAura, para qué, con quién los compartimos y cuáles son tus derechos (Ley General de Protección de Datos de Brasil — LGPD). Sustituye a la política del 01/12/2026 (versión 2026-12-01). Qué cambió: fecha de nacimiento y autorización del responsable para menores (puntos 2 y 10), reglas de edad para la corrección por IA y para la compartición con un profesor (puntos 5 y 9), denuncias dentro de la app y nuevos plazos de conservación (punto 7).

## 1. Responsable y contacto

Responsable: Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, Rua CB-5, n.º 77, Residencial Cléa Borges, CEP 74884-702, Goiânia, Goiás, Brasil.
Encargado de protección de datos: el propio responsable, a través de marketing@lucksrei.com. Conforme a la Resolución CD/ANPD n.º 2/2022, los agentes de tratamiento de pequeño porte pueden quedar dispensados de designar encargado, siempre que mantengan un canal de comunicación con los titulares, que es este.
Canal de privacidad y soporte: marketing@lucksrei.com · https://lucksrei.com/projects/aura/support/

## 2. Datos que tratamos

| Categoría | Ejemplos |
|---|---|
| Cuenta | correo, contraseña (**no se guarda en texto plano**; las credenciales las gestiona el servicio de autenticación), confirmación de correo |
| Acceso con Google o Apple | nombre, correo e identificador único que entrega el proveedor; con Google, también la dirección (URL) de la foto de perfil; con Apple, tu correo real o la dirección oculta ("Ocultar mi correo"). Detalles en el punto 2.1 |
| Perfil | nombre y nombre de usuario, objetivo de estudio (ENEM, Vestibulares o Concursos), año del examen; idioma y tema quedan solo en el dispositivo. Las cuentas antiguas pueden tener "materias de interés" guardadas, que la app ya no usa |
| Edad | **fecha de nacimiento** (día, mes y año) indicada por ti, o por quien creó la cuenta, en la pantalla de edad, y lo que de ella se deriva: si la cuenta es de una persona menor de 18 años y si necesita autorización del responsable. No pedimos documentos, fotos ni biometría. A las cuentas creadas antes de la versión 1.3.1 se les puede pedir la fecha en el próximo acceso |
| Responsable | cuando se necesita la autorización del responsable: el **correo del responsable** (indicado por el menor), la declaración del responsable (mayor de 18 años y representante legal), los alcances concedidos o negados (uso de la app; compartición de desempeño con un profesor), fecha y hora, versión del texto mostrado, método y un **código irreversible (hash) de la IP**. El enlace de autorización es de **un solo uso**: guardamos solo el hash del token, nunca el token. También guardamos un hash del correo del responsable, solo para limitar abusos |
| Compartición con un profesor | registro de la autorización, de su revocación y de la verificación de elegibilidad (para menores, la autorización del responsable) |
| Denuncias | cuando usas "Denunciar esta corrección" (corrección de redacción por IA) o reportas un error en una pregunta: tu ID de usuario, la corrección o la pregunta, el motivo y el texto opcional que escribas |
| Estudio | respuestas, progreso por materia/tema, simulacros, racha de días y puntos |
| Redacciones | tema, texto, borrador y resultado de la corrección (nota estimada y comentarios) |
| Profesor | vínculo con un profesor asociado (cuando exista) y tus consentimientos. Si eres profesor asociado (por invitación del administrador): nombre de difusión, código, porcentaje y clave Pix para pagar comisiones, tratados en el portal de profesores |
| Suscripción y pagos | plan, período, importes e identificadores de transacción. **No recibimos ni guardamos números de tarjeta.** |
| Aceptaciones | registro de qué versión de los Términos y de esta Política aceptaste, cuándo, por qué vía (registro o app) y en qué plataforma (Android, iOS o Web) |
| Registros de acceso | dirección IP y fecha/hora de acceso, según exige la ley |

### 2.1 Acceso con Google o Apple, contraseña y recuperación de cuenta

- Puedes crear la cuenta con correo y contraseña, o **entrar con Google o Apple**. En ese caso recibimos del proveedor, según tu autorización: **nombre, correo y un identificador único** de tu cuenta en el proveedor; Google también informa la dirección (URL) de la foto de tu perfil, que el servicio de autenticación registra, pero que la app no usa ni muestra. Apple puede entregar tu correo real o una **dirección oculta** ("Ocultar mi correo"); usamos la que Apple proporcione. Apple entrega el nombre solo en el primer acceso. No recibimos tu contraseña de Google ni de Apple.
- Para cuentas nuevas creadas con estos proveedores pedimos **nombre y nombre de usuario** (puedes editar lo que sugiera el proveedor) y la **aceptación de los Términos y de esta Política**.
- **No hay una pantalla para conectar o desconectar proveedores.** Si entras con Google o Apple usando el mismo correo de una cuenta que ya existe y cuyo correo ya fue comprobado, el acceso se asocia a esa cuenta; con un correo distinto (por ejemplo, "Ocultar mi correo"), se crea una cuenta nueva.
- Puedes **crear o cambiar una contraseña** en Perfil → Mi cuenta → Seguridad y recuperarla desde la pantalla de acceso. Las contraseñas **no se guardan en texto plano**: las credenciales las gestiona el servicio de autenticación (Supabase).
- **Cómo dejar de usar el proveedor:** puedes quitar el acceso de AprovaAura en la configuración de tu cuenta de Google o Apple (Apple: Ajustes → tu nombre → Iniciar sesión con Apple). Esto impide nuevos accesos por ese proveedor, pero **no elimina** tu cuenta ni tus datos aquí; si no tienes contraseña, crea una antes para seguir entrando. Para borrarlo todo, elimina la cuenta (punto 8): los datos de acceso con el proveedor se borran y, en el caso de Apple, el token se revoca.
- Guardamos, cifrado, el **token de renovación de Apple**, solo para poder **revocarlo cuando elimines la cuenta** (punto 8).
- **Prueba gratuita sin repetición**: para evitar que la misma prueba se use varias veces, guardamos un **código irreversible (hash con sal) del identificador del proveedor**, sin correo y sin vínculo con tu cuenta.
- **Confirmación y recuperación de cuenta**: te enviamos por correo un código de confirmación y, si lo pides, un código o enlace para restablecer la contraseña.

## 3. Finalidades y bases legales (LGPD, art. 7)

| Finalidad | Base legal |
|---|---|
| Crear y mantener tu cuenta, autenticar, confirmar correo, enviar correos transaccionales | Ejecución de contrato (art. 7, V) |
| Prestar el Servicio: preguntas, simulacros, progreso, personalización por materias | Ejecución de contrato (art. 7, V) |
| Entrar con Google o Apple | Ejecución de contrato (art. 7, V) |
| Evitar la repetición de la prueba gratuita (código irreversible del identificador del proveedor) | Interés legítimo (art. 7, IX) |
| Corregir redacciones por IA cuando lo solicites | Ejecución de contrato (art. 7, V), a tu pedido; ver apartado 5 |
| Cobro, acceso de pago, conciliación financiera, cortesías | Ejecución de contrato (art. 7, V) y obligación legal (art. 7, II) |
| Conservación de registros de acceso y de datos fiscales/financieros | Obligación legal (art. 7, II) |
| Compartir tus estadísticas con el profesor que te refirió | **Consentimiento** específico y revocable (art. 7, I); para menores de 18 años, **autorización del representante legal** |
| Pedir la fecha de nacimiento, aplicar las reglas por edad, pedir, registrar y permitir revocar la autorización del responsable, y enviar correos al responsable (solicitud, confirmación y aviso) | Protección del interés superior del niño y del adolescente y cumplimiento de obligación legal o regulatoria (LGPD, art. 14 y art. 7, II); para niños, **consentimiento específico y destacado** de uno de los padres o del responsable (art. 14, §1). El correo del responsable se usa solo para eso |
| Recibir y tratar denuncias sobre correcciones de IA y errores en preguntas | Interés legítimo (art. 7, IX) y seguridad del Servicio |
| Seguridad, prevención de fraude y abuso, diagnóstico de fallas | Interés legítimo (art. 7, IX), con evaluación de impacto y sin perjudicar tus derechos |
| Registrar tus aceptaciones de Términos y Política | Obligación legal y ejercicio regular de derechos (art. 7, II y VI) |

No vendemos datos, y **no hacemos perfilado conductual ni publicidad conductual**.

## 4. Con quién compartimos (encargados del tratamiento)

Estos proveedores tratan datos en nuestro nombre, en la medida necesaria:

| Proveedor | Qué recibe |
|---|---|
| **Supabase** (base de datos, autenticación, funciones, almacenamiento) | cuenta, perfil, progreso, respuestas, redacciones, vínculo con profesor, consentimientos, registros de pago (importes e IDs de transacción, sin tarjeta) y aceptaciones |
| **Cloudflare** (alojamiento web y entrega de contenido) | datos de red necesarios para entregar la app web (como la IP), contenido servido |
| **Proveedores de IA** (Groq y Cloudflare Workers AI; Google Gemini no se usa) | solo tema, textos de apoyo, texto de la redacción y criterios, **sin tus identificadores**; para menores de 18 años, solo en las condiciones del punto 5 |
| **Resend** (correos transaccionales) | tu correo, el correo del responsable (cuando se pide autorización) y el contenido del mensaje (por ejemplo, el código de confirmación o el enlace de autorización) |
| **Google** y **Apple** (acceso) | los proveedores reciben la solicitud de acceso y nos devuelven nombre, correo e identificador, según tu autorización; Apple también recibe la revocación del token cuando eliminas la cuenta. Rigen sus propias políticas |
| **Apple (App Store)** y **Google Play** | datos de la compra/suscripción hecha en la respectiva tienda, según sus políticas; no vemos tu tarjeta |
| **Mercado Pago** | datos de pago en la web (tarjeta o Pix), tratados por Mercado Pago; no vemos tu tarjeta |
| **Profesor asociado** (solo con tu consentimiento) | solo estadísticas de rendimiento, apartado 9 |

También podemos divulgar datos cuando la ley o una orden de autoridad lo exija.

## 5. Corrección de redacciones y proveedores de IA

- **Situación actual: la corrección de redacciones por IA está disponible** para quien tiene acceso Premium o prueba activa y cumple las reglas de edad de abajo. La IA sirve **exclusivamente** para corregir redacciones que envíes: no hay chatbot ni conversación libre. El límite es de **3 correcciones por día** por usuario, sumadas entre todos los proveedores.
- **Reglas de edad**: los adultos pueden usarla. Para **menores de 18 años**, la corrección por IA solo se libera **con la autorización del responsable** (punto 10); sin ella, la redacción queda guardada, no se envía nada al proveedor y no se descuenta ninguna corrección del límite. [CONDICIONAL-IA18: la migration 20270102000100 aplica hoy a la IA el corte de uso (16 años); el servidor de la 1.3.1 debe aplicar el corte de 18 años (configurable) antes de publicar esta Política. Si el corte final es otro, ajustar este punto y el punto 10.]
- La corrección usa **proveedores de IA externos**, en orden de prioridad, con cambio automático si el primero no está disponible o sin cuota: hoy **Groq** y **Cloudflare Workers AI**. **Google Gemini** sigue integrado, pero **no se usa** y en ningún caso recibiría datos de menores (los términos de su plan gratuito usan el contenido para mejorar productos y prohíben aplicaciones usadas por menores de 18 años). Si cambiamos de proveedor, actualizaremos esta Política antes. La elección entre ellos es interna.
- Enviamos **sin identificadores**: ningún nombre, correo, ID de cuenta, fecha de nacimiento ni nombre de usuario. El texto de la redacción, sin embargo, es contenido que **tú escribiste**; **evita incluir datos personales tuyos o de terceros**. No registramos en nuestros logs el texto de la redacción ni la respuesta completa de la IA; guardamos solo conteos de uso y códigos de error, sin contenido. La redacción y la corrección quedan guardadas en tu cuenta como historial.
- Según la documentación oficial de los proveedores consultada el 01/12/2026: **Cloudflare** informa que el contenido procesado en Workers AI no se usa para entrenar modelos y que, en la inferencia estándar, las entradas y salidas no se retienen después de la respuesta (puede haber retención si se activan funciones como AI Gateway, con registro o caché; **no las usamos**: llamamos a la API de Workers AI directamente); **Groq** informa que, por defecto, no retiene datos de inferencia, que puede conservar registros temporales hasta 30 días por fiabilidad y prevención de abuso, que ofrece la opción de retención cero (ZDR) y que, por contrato, no puede usar entradas y salidas para entrenar modelos sin permiso del cliente; Groq almacena datos en la nube en Estados Unidos. [CONDICIONAL-ZDR: si la retención cero de Groq se activa en la cuenta antes de la publicación, agregar "y la retención cero está activada en nuestra cuenta"; si no se activa, quitar este marcador y mantener el texto anterior.] Estos proveedores pueden procesar datos fuera de Brasil. No controlamos esos plazos.
- La corrección es **generada por inteligencia artificial**, puede contener errores y es **apoyo al estudio y estimación de práctica, no nota oficial del ENEM** ni dictamen de un tribunal examinador o de un profesor. Si prefieres, no uses la corrección por IA: el resto de la app no depende de ella.
- **Denuncia dentro de la app**: en el resultado de la corrección, el botón **"Denunciar esta corrección"** permite informar que es incorrecta, ofensiva o inadecuada (con texto opcional de hasta 500 caracteres). Cada corrección se puede denunciar una vez; las denuncias las analiza el administrador y se usan para mejorar el servicio. También puedes escribir a marketing@lucksrei.com.

## 6. Transferencia internacional

La base de datos y la autenticación (Supabase) están en la región São Paulo (sa-east-1, AWS). Nuestros proveedores (como Supabase, Cloudflare, Resend, Google, Apple, Mercado Pago y, para la corrección por IA, Groq y Cloudflare) pueden procesar datos en otros países, incluso fuera de Brasil, como Estados Unidos. Estas transferencias observan los arts. 33 y siguientes de la LGPD y la Resolución CD/ANPD n.º 19/2024 y dependen de los acuerdos de tratamiento de datos que publica cada proveedor. Por lo que consultamos el 01/12/2026, el acuerdo de Groq (vigente desde 15/10/2025) cita cláusulas contractuales tipo de la Unión Europea, del Reino Unido y de Suiza, y el de Cloudflare (versión 6.4, de 03/04/2026) cita cláusulas tipo de la UE, el Data Privacy Framework y certificaciones CBPR/PRP; **no identificamos en esos acuerdos una cláusula específica para la LGPD**. Por eso adoptamos medidas de minimización (envío sin identificadores ni datos de contacto) y, para menores, autorización del responsable antes de cualquier envío a la IA. Puedes pedir más información por el canal de atención.

## 7. Conservación

- **Cuenta, perfil, progreso, redacciones y fecha de nacimiento**: mientras exista la cuenta; se borran al eliminarla (punto 8).
- **Correo del responsable**: se borra cuando la solicitud vence (7 días), se cancela o se sustituye, y siempre que se elimina la cuenta; mientras la autorización esté activa, se conserva para enviar confirmaciones y avisos al responsable.
- **Registro de las autorizaciones del responsable** (alcances, fechas, versión del texto, hash de IP): mientras exista la cuenta, para comprobar el consentimiento y permitir la revocación; se borra con la cuenta.
- **Denuncias sobre correcciones o preguntas**: mientras exista la cuenta; la denuncia de una corrección no contiene el texto de la redacción.
- **Registros de acceso**: **6 meses**, por obligación legal (Marco Civil de Internet, art. 15).
- **Datos financieros** (importes, fechas, IDs de transacción): **anonimizados y conservados** durante el plazo exigido por obligación legal/fiscal, según la legislación fiscal y tributaria aplicable.
- **Registro de aceptaciones** de los Términos y de la Política: durante el tiempo necesario para comprobar el consentimiento y el cumplimiento de obligaciones.
- Datos enviados a los proveedores de IA: sin retención por defecto, según la documentación de cada uno (Groq puede conservar registros hasta 30 días); no controlamos ese plazo.

## 8. Eliminación de cuenta

Puedes eliminar la cuenta **en la app (Perfil → Eliminar cuenta)** o en https://lucksrei.com/projects/aura/data-deletion/. En la cuenta de un menor, el **responsable** también puede eliminarla por el enlace de autorización (punto 10), en dos pasos. La acción es permanente.

- **Se borra**: perfil, fecha de nacimiento, progreso, respuestas, redacciones, vínculos y consentimientos asociados, registros de autorización del responsable y el correo del responsable, denuncias y datos de acceso.
- **Revocación de token (Apple)**: si entraste con Apple, revocamos el token guardado **antes** de borrar la cuenta (también cuando la eliminación la pide el responsable). Si Apple no responde, la eliminación **no se completa** y se puede intentar de nuevo.
- **Anonimizado y conservado**: registros financieros, sin vínculo contigo, por obligación legal.
- **Retenido por ley**: registros de acceso durante 6 meses.
- La eliminación **no cancela las suscripciones hechas en tiendas** (Apple/Google): cancélalas en la tienda.

## 9. Indicación de profesor y compartición de desempeño

Son cosas **separadas**:

**Vínculo comercial (indicación)**: la indicación de un profesor es opcional y se puede hacer al registrarte o después, en **Mi cuenta**. El vínculo sirve para calcular la comisión del profesor sobre pagos hechos **después** del vínculo; **no depende** de la compartición de desempeño y no cambia el precio que pagas. El profesor ve, en el portal, **indicadores comerciales agregados**, la situación comercial de cada vínculo (prueba, suscripción, vencida o cortesía, y el plan) identificada solo por una **etiqueta seudónima**, y sus comisiones. **No ve** tu nombre, correo, estadísticas de estudio, redacciones, respuestas, credenciales ni datos de pago.

**Compartición de desempeño (autorización separada)**: vale para usuarios de **cualquier edad** y solo ocurre con **autorización registrada**. Activas o desactivas la compartición en **Mi cuenta → Acompañamiento del profesor** [CONDICIONAL-UI: confirmar el nombre y la ruta de la tarjeta en la versión final de la app]. Para **menores de 18 años**, hace falta **antes** la autorización **separada** del **padre, la madre o el representante legal** para esa compartición (alcance "compartición" del enlace de autorización, punto 10); el responsable puede revocarla **por separado**, sin afectar el uso de la app, y revocarla desactiva también el consentimiento del alumno. Sin ella la compartición queda **bloqueada** y el profesor no ve datos individuales. Para **adultos**, la compartición depende de tu autorización registrada y de la elegibilidad verificada por nosotros; la simple declaración de ser adulto no basta. Con la autorización, el profesor ve la **identificación necesaria (nombre y nombre de usuario), preguntas respondidas, aciertos y errores, desempeño por materia, actividad, evolución y la situación Premium**, y **nunca** correo, contraseña, credenciales, datos de pago o financieros, ni redacciones completas. La autorización puede revocarse **en cualquier momento**, en la app, por el responsable (si es menor) o por el canal de soporte: la revocación detiene el acceso del profesor a los datos individuales, **sin deshacer el vínculo comercial** ni borrar comisiones ya generadas. Guardamos el historial de autorizaciones, revocaciones y verificaciones como comprobante.

## 10. Niños y adolescentes

AprovaAura puede ser usado por **personas de todas las edades**, incluidos niños y adolescentes. **No somos un servicio dirigido a niños** y no estamos en las categorías infantiles de las tiendas; la clasificación por edades de una tienda informa el contenido y **no es un límite de edad** para usar la app. Tratamos los datos de niños y adolescentes **en su interés superior**, conforme al art. 14 de la LGPD, y observamos el ECA Digital (Ley n.º 15.211/2025) y las orientaciones de la ANPD, en especial el Enunciado CD/ANPD n.º 1/2023.

### 10.1 Fecha de nacimiento

- En el primer acceso a la versión 1.3.1 (o al crear la cuenta) pedimos la **fecha de nacimiento** en una pantalla neutra: día, mes y año, sin valor precargado y sin indicar edad mínima. Guardamos solo la fecha, para saber si hay restricción de edad y cuándo termina; **no pedimos documentos, fotos ni biometría**.
- La fecha es **informada por ti**: no es verificación de identidad. Una vez que un menor la informa, la fecha no puede cambiarse en la app a una edad mayor (solo por soporte, con comprobación razonable).

### 10.2 Reglas por edad

- **Menores de 16 años**: el uso de la app depende de la **autorización del responsable**. El límite actual es 16 años; es una configuración que podemos ajustar, informándolo aquí, y **no** un límite legal universal.
- **Menores de 18 años**: la **compartición de desempeño con un profesor** (punto 9) y la **corrección por IA** (punto 5) dependen de autorización del responsable, en alcances separados.
- **16 y 17 años**: sin autorización de uso, pero con las exigencias anteriores para compartición e IA.
- **18 años o más**: sin autorización de responsable.
- Mientras no exista la autorización exigida, la cuenta de un menor queda **sin acceso al contenido ni a las compras**, y solo puede informar la edad, pedir la autorización, ver los Términos y esta Política, salir y eliminar la cuenta. La **prueba de 72 horas solo comienza** cuando se cumple la exigencia.
- Las **cuentas antiguas** sin fecha de nacimiento siguen funcionando hasta que la app pida la fecha; después siguen las reglas anteriores.

### 10.3 Cómo pedimos la autorización del responsable

- El menor indica el **correo del responsable** (distinto del suyo). Enviamos al responsable un mensaje con un **enlace de un solo uso, válido por 7 días**. Quien abre el enlace ve el nombre del menor y su correo parcialmente oculto, **declara ser mayor de 18 años y representante legal** del menor y elige, **por separado**, si autoriza el **uso de la app** y la **compartición de desempeño con un profesor** (la compartición es opcional y viene sin marcar).
- Registramos: versión del texto mostrado, alcances, fecha y hora, método y un hash de la IP. El responsable recibe un **mensaje de confirmación** con la forma de revocar [CONDICIONAL-UI: confirmar que el correo de confirmación está implementado en la 1.3.1; las plantillas de correo se desarrollan por separado].
- Si el responsable no responde en 7 días, la solicitud **vence** y se borra su correo; el menor puede pedir de nuevo. Para evitar abusos limitamos el número de solicitudes por cuenta y por correo de responsable.
- Para niños, el correo del responsable se usa **solo** para pedir la autorización (LGPD, art. 14, §3).

### 10.4 Límite de esta autorización (léelo)

**Un correo confirmado no es verificación de identidad.** No podemos probar que quien abrió el enlace sea realmente adulto o representante legal del menor, ni queremos recopilar documentos o biometría de las familias para eso, por respeto a la minimización de datos. Hacemos **esfuerzos razonables, considerando las tecnologías disponibles** (LGPD, art. 14, §5): enlace de un solo uso con plazo, declaración del responsable, correo distinto del del menor, límites contra abuso y registro. Por eso **no decimos que la edad o el responsable hayan sido "verificados"**. Si crees que hubo un error o un uso indebido, escríbenos (marketing@lucksrei.com); podemos revisar y, si corresponde, revocar la autorización.

### 10.5 Derechos del responsable

Con el mismo enlace, el responsable puede, **en cualquier momento**: ver la situación; **conceder o revocar cada autorización por separado** (revocar el uso vuelve a bloquear el acceso del menor; revocar la compartición detiene el acceso del profesor); y **eliminar la cuenta** del menor, en dos pasos (punto 8). También puede pedir acceso, corrección y eliminación de los datos del menor en marketing@lucksrei.com (punto 11).

### 10.6 Compras

Los menores sin la autorización exigida no contratan ni restauran suscripciones. El pago siempre se hace en la cuenta de la tienda o con el medio de pago de quien paga, y el responsable responde por las suscripciones hechas bajo su autorización.

### 10.7 Señales de edad de las tiendas

Hoy **no usamos** las señales de edad que ofrecen las tiendas (Play Age Signals y Declared Age Range, de Apple). Si empezamos a usarlas, actualizaremos esta Política y las usaremos **solo** para adecuar la experiencia a la edad y cumplir la ley, nunca para publicidad, perfilado o análisis.

### 10.8 Territorio y COPPA

AprovaAura está dirigido al público brasileño (ENEM, exámenes de ingreso y concursos) y, en Google Play, está disponible **solo en Brasil** (verificado en Play Console el 01/12/2026). [CONDICIONAL-TERRITORIO: verificar en App Store Connect > Disponibilidad los países de la App Store y ajustar esta frase; si hay distribución en Estados Unidos, describir el tratamiento de COPPA.] No nos dirigimos a niños de otros países. Si algún día el servicio se ofrece en Estados Unidos o en la Unión Europea, actualizaremos esta Política antes y, mientras no haya un método adecuado de consentimiento parental, la compartición con un profesor quedará bloqueada para menores de 13 años fuera de Brasil.

### 10.9 Otros compromisos

**Sin perfilado de comportamiento y sin publicidad comportamental.** La app no tiene anuncios, chat, feed ni interacción entre usuarios, y no usa funciones de uso compulsivo. La redacción enviada a la IA no lleva identificadores (punto 5).

## 11. Tus derechos

Según el art. 18 de la LGPD, puedes solicitar: confirmación del tratamiento; acceso; corrección; anonimización, bloqueo o eliminación de datos innecesarios; portabilidad; información sobre comparticiones; información sobre la posibilidad de no consentir y sus consecuencias; revocación del consentimiento; y revisión de decisiones automatizadas. Solicítalo por el canal de privacidad/DPO. También puedes reclamar ante la Autoridad Nacional de Protección de Datos de Brasil (ANPD).

## 12. Seguridad

Usamos HTTPS, control de acceso a nivel de fila (cada usuario accede solo a sus datos), contraseñas no guardadas en texto plano (credenciales gestionadas por el servicio de autenticación), segregación de encargados y acceso administrativo auditado. Ningún sistema es 100 % seguro; ante un incidente relevante, te lo comunicaremos a ti y a la ANPD según la ley.

## 13. Cambios en esta Política

Los cambios materiales se avisarán con antelación y, cuando se exija, pediremos nueva aceptación. Cada versión tiene número y fecha de vigencia.
