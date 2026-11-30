# Política de Privacidad — AprovaAura

Versión 2026-12-01.

> (Traducción del texto en portugués de Brasil. En caso de divergencia, prevalece el texto pt-BR.)

Esta Política explica qué datos trata AprovaAura, para qué, con quién los compartimos y cuáles son tus derechos (Ley General de Protección de Datos de Brasil — LGPD). Sustituye a la política del 28/09/2026

## 1. Responsable y contacto

Responsable: Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, **[ENDEREÇO DO CONTROLADOR — PENDENTE]**.
Encargado de protección de datos: el propio responsable, a través de marketing@lucksrei.com. Conforme a la Resolución CD/ANPD n.º 2/2022, los agentes de tratamiento de pequeño porte pueden quedar dispensados de designar encargado, siempre que mantengan un canal de comunicación con los titulares, que es este.
Canal de privacidad y soporte: marketing@lucksrei.com · https://lucksrei.com/projects/aura/support/

## 2. Datos que tratamos

| Categoría | Ejemplos |
|---|---|
| Cuenta | correo, contraseña (**no se guarda en texto plano**; las credenciales las gestiona el servicio de autenticación), confirmación de correo |
| Acceso con Google o Apple | nombre, correo e identificador único que entrega el proveedor; con Google, también la dirección (URL) de la foto de perfil; con Apple, tu correo real o la dirección oculta ("Ocultar mi correo"). Detalles en el punto 2.1 |
| Perfil | nombre y nombre de usuario, objetivo de estudio (ENEM, Vestibulares o Concursos), año del examen; idioma y tema quedan solo en el dispositivo. Las cuentas antiguas pueden tener "materias de interés" guardadas, que la app ya no usa |
| Elegibilidad para compartir desempeño | solo si activas la compartición con un profesor, y tras verificar la elegibilidad (criterio en definición). No preguntamos la edad en el registro y **no recopilamos fecha de nacimiento**; la edad autodeclarada por sí sola no basta. |
| Estudio | respuestas, progreso por materia/tema, simulacros, racha de días y puntos |
| Redacciones | tema, texto, borrador y resultado de la corrección (nota estimada y comentarios) |
| Profesor | vínculo con un profesor asociado (cuando exista) y tus consentimientos |
| Suscripción y pagos | plan, período, importes e identificadores de transacción. **No recibimos ni guardamos números de tarjeta.** |
| Aceptaciones | registro de qué versión de los Términos y de esta Política aceptaste, y cuándo |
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
| Compartir tus estadísticas con el profesor que te refirió | **Consentimiento** específico y revocable (art. 7, I) |
| Seguridad, prevención de fraude y abuso, diagnóstico de fallas | Interés legítimo (art. 7, IX), con evaluación de impacto y sin perjudicar tus derechos |
| Registrar tus aceptaciones de Términos y Política | Obligación legal y ejercicio regular de derechos (art. 7, II y VI) |

No vendemos datos, y **no hacemos perfilado conductual ni publicidad conductual**.

## 4. Con quién compartimos (encargados del tratamiento)

Estos proveedores tratan datos en nuestro nombre, en la medida necesaria:

| Proveedor | Qué recibe |
|---|---|
| **Supabase** (base de datos, autenticación, funciones, almacenamiento) | cuenta, perfil, progreso, respuestas, redacciones, vínculo con profesor, consentimientos, registros de pago (importes e IDs de transacción, sin tarjeta) y aceptaciones |
| **Cloudflare** (alojamiento web y entrega de contenido) | datos de red necesarios para entregar la app web (como la IP), contenido servido |
| **Proveedores de IA gratuitos** (Groq y Cloudflare Workers AI; Google Gemini solo si se habilita) | solo tema, textos de apoyo, texto de la redacción y criterios, **sin tus identificadores** |
| **Resend** (correos transaccionales) | tu correo y el contenido del mensaje (por ejemplo, el código de confirmación) |
| **Google** y **Apple** (acceso) | los proveedores reciben la solicitud de acceso y nos devuelven nombre, correo e identificador, según tu autorización; Apple también recibe la revocación del token cuando eliminas la cuenta. Rigen sus propias políticas |
| **Apple (App Store)** y **Google Play** | datos de la compra/suscripción hecha en la respectiva tienda, según sus políticas; no vemos tu tarjeta |
| **Mercado Pago** | datos de pago en la web (tarjeta o Pix), tratados por Mercado Pago; no vemos tu tarjeta |
| **Profesor asociado** (solo con tu consentimiento) | solo estadísticas de rendimiento, apartado 9 |

También podemos divulgar datos cuando la ley o una orden de autoridad lo exija.

## 5. Corrección de redacciones y proveedores de IA

- **Situación actual: la corrección de redacciones por IA está desactivada y ninguna redacción se envía a proveedores de IA.** Solo se activará tras ser validada y de actualizar este texto. La IA sirve **exclusivamente** para corregir redacciones: no hay chatbot ni conversación libre. El límite es de **3 correcciones por día** por usuario, sumadas entre todos los proveedores.
- Al activarse, la corrección usa **proveedores de IA en plan gratuito**, por orden de prioridad, con cambio automático si el primero no está disponible o agotó su cuota: **Groq** y **Cloudflare Workers AI**. **Google Gemini** sigue integrado pero **deshabilitado por defecto**, porque los términos del plan gratuito de Google exigen 18 años o más y permiten usar el contenido para mejorar productos. No necesitas saber qué proveedor procesó tu redacción; la elección es interna.
- Enviamos **sin identificadores**: ningún nombre, correo, ID de cuenta o nombre de usuario. El texto de la redacción, sin embargo, es contenido que **tú escribiste**; evita incluir datos personales tuyos o de terceros. No registramos en nuestros logs el texto de la redacción ni la respuesta completa de la IA; guardamos solo conteos de uso y códigos de error, sin contenido.
- Según la documentación oficial consultada el 26/11/2026: Cloudflare informa que el contenido enviado a Workers AI no se usa para entrenar modelos y no se conserva tras la respuesta; Groq informa que, por defecto, las entradas y salidas no se conservan, pudiendo haber logs de hasta 30 días por fiabilidad y prevención de abuso. Estos proveedores pueden procesar datos fuera de Brasil.** Antes de habilitar la corrección por IA para el público, revisaremos los términos de esos proveedores sobre menores y la LGPD y actualizaremos esta Política.
- La nota es **apoyo al estudio y estimación de práctica, no nota oficial del ENEM**. Si prefieres, no uses la corrección por IA: el resto de la app no depende de ella.

## 6. Transferencia internacional

La base de datos y la autenticación (Supabase) están alojadas en la región São Paulo (sa-east-1, AWS). Nuestros proveedores (como Supabase, Cloudflare, Resend, Google, Apple, Mercado Pago y, cuando la corrección por IA esté disponible, Groq) pueden procesar datos en otros países, incluso fuera de Brasil, como Estados Unidos. Estas transferencias observan los arts. 33 y siguientes de la LGPD y la Resolución CD/ANPD n.º 19/2024, y se apoyan en los términos de tratamiento de datos que cada proveedor publica (acuerdos de tratamiento de datos con cláusulas contractuales de protección). Puedes pedir más información por el canal de atención.

## 7. Conservación

- **Cuenta, perfil, progreso y redacciones**: mientras exista la cuenta; se borran al eliminarla (apartado 8).
- **Registros de acceso**: **6 meses**, por obligación legal (Marco Civil de Internet de Brasil, art. 15).
- **Datos financieros** (importes, fechas, IDs de transacción): **anonimizados y conservados** por el plazo exigido por obligación legal/fiscal. Plazo exacto: por el plazo previsto en la legislación fiscal y tributaria aplicable.
- **Registro de aceptaciones**: el tiempo necesario para probar el consentimiento y el cumplimiento.
- Datos enviados a proveedores de IA: sin retención por defecto según la documentación de cada uno (Groq puede guardar logs hasta 30 días); no controlamos ese plazo.

## 8. Eliminación de cuenta

Puedes eliminar tu cuenta **en la app (Perfil → Eliminar cuenta)** o en https://lucksrei.com/projects/aura/data-deletion/. La acción es permanente.

- **Se borra**: perfil, progreso, respuestas, redacciones, vínculos y consentimientos asociados, datos de acceso.
- **Revocación de token (Apple)**: si entraste con Apple, revocamos el token guardado **antes** de eliminar la cuenta. Si Apple no responde, la eliminación **no se completa** y puedes intentarlo de nuevo.
- **Se anonimiza y conserva**: registros financieros, sin vínculo contigo, por obligación legal.
- **Se retiene por ley**: registros de acceso durante 6 meses.
- La eliminación **no cancela las suscripciones de las tiendas** (Apple/Google): cancélalas en la tienda.

## 9. Indicación de profesor y compartición de desempeño

Son cosas **separadas**:

**Vínculo comercial (indicación)**: elegir un profesor es opcional y puede hacerse en el registro o después, en **Mi cuenta**. El vínculo sirve para calcular la comisión del profesor sobre pagos hechos **después** del vínculo; **no depende** de compartir tu desempeño ni cambia el precio que pagas. En el portal el profesor ve **indicadores comerciales agregados**, la situación comercial de cada vínculo (prueba, suscripción, vencido o cortesía, y el plan) identificada solo por una **etiqueta seudónima**, y sus comisiones. **No ve** tu nombre, usuario, correo, fecha de creación de la cuenta, estadísticas de estudio, redacciones, respuestas, credenciales ni datos de pago.

**Compartición de desempeño (autorización separada)**: viene **desactivada por defecto** y **no está disponible en esta versión de la app**; si se ofrece, solo podrás activarla **tú**, cuando tu **elegibilidad haya sido verificada**. La edad autodeclarada, por sí sola, **no** se considera verificación suficiente, y **la edad desconocida no se trata como mayoría de edad**: sin elegibilidad verificada la compartición queda **bloqueada** y el profesor no ve tus datos individuales. No exigimos fecha de nacimiento, documentos ni servicios de pago para esto. **[PENDIENTE-DUEÑO/abogado: criterio y método de verificación de elegibilidad, en estudio.]** Quien se declaró menor de 18 no puede activarla. Con la elegibilidad verificada y tu autorización el profesor ve tu **nombre, usuario y estadísticas de desempeño** (preguntas, aciertos, actividad), y **nunca** redacciones completas, correo, contraseña, credenciales ni datos de pago. Cuando exista, podrás revocar **en cualquier momento**: revocar detiene el acceso del profesor a tus datos individuales **sin deshacer el vínculo comercial** ni borrar comisiones ya generadas. Guardamos el historial de autorizaciones, revocaciones y verificaciones como prueba.

## 10. Niños y adolescentes

Tratamos datos de niños y adolescentes en su **mejor interés** (LGPD, art. 14) y conforme a la legislación aplicable (incluido el ECA Digital, Ley 15.211/2025).

- **No preguntamos la edad en el registro** ni exigimos fecha de nacimiento o documentos. La edad autodeclarada no es una verificación rigurosa y, por sí sola, no habilita nada que dependa de la mayoría de edad.
- **Sin perfilado conductual y sin publicidad conductual.** La app no usa recursos de uso compulsivo.
- **Compartición de desempeño con un profesor: desactivada por defecto y bloqueada hasta verificar la elegibilidad; la edad desconocida no cuenta como mayoría de edad.**
- AprovaAura **no está restringida a mayores de 18 años**: atiende estudiantes de ENEM y vestibulares, incluidos adolescentes (decisión del titular, 24/11/2026).
- Para niños (menores de 12 años), la LGPD exige consentimiento específico de al menos uno de los padres o responsable legal. Por eso, el uso por niños menores de 12 años debe darse con el consentimiento y el acompañamiento de su madre, padre o responsable legal, quienes pueden solicitar acceso, corrección o eliminación de los datos por el canal de privacidad. Las suscripciones de pago de menores requieren la conformidad del responsable.
- Los responsables pueden solicitar acceso, corrección o eliminación de los datos de un menor por el canal de privacidad.

## 11. Tus derechos

Según el art. 18 de la LGPD, puedes solicitar: confirmación del tratamiento; acceso; corrección; anonimización, bloqueo o eliminación de datos innecesarios; portabilidad; información sobre comparticiones; información sobre la posibilidad de no consentir y sus consecuencias; revocación del consentimiento; y revisión de decisiones automatizadas. Solicítalo por el canal de privacidad/DPO. También puedes reclamar ante la Autoridad Nacional de Protección de Datos de Brasil (ANPD).

## 12. Seguridad

Usamos HTTPS, control de acceso a nivel de fila (cada usuario accede solo a sus datos), contraseñas no guardadas en texto plano (credenciales gestionadas por el servicio de autenticación), segregación de encargados y acceso administrativo auditado. Ningún sistema es 100 % seguro; ante un incidente relevante, te lo comunicaremos a ti y a la ANPD según la ley.

## 13. Cambios en esta Política

Los cambios materiales se avisarán con antelación y, cuando se exija, pediremos nueva aceptación. Cada versión tiene número y fecha de vigencia.
