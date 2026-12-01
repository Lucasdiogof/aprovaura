import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/age/domain/age_status.dart';

/// Textos da adequação para menores (tela de idade, pedido ao responsável, página pública do responsável
/// e Minha conta). Tom neutro: nenhuma idade mínima, nenhuma urgência.
class AgeStrings {
  const AgeStrings(this.language);
  final AppLanguage language;

  /// 'pt' | 'en' | 'es' (parâmetro `lang` da Edge Function).
  String get code => switch (language) {
    AppLanguage.portuguese => 'pt',
    AppLanguage.english => 'en',
    AppLanguage.spanish => 'es',
  };

  /// Idioma a partir do `lang=` do link (ou null).
  static AppLanguage? parse(String? code) => switch (code) {
    'pt' => AppLanguage.portuguese,
    'en' => AppLanguage.english,
    'es' => AppLanguage.spanish,
    _ => null,
  };

  String _t(String pt, String en, String es) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };

  // ---- Compartilhado ----
  String get signOut => _t('Sair', 'Sign out', 'Salir');
  String get privacy =>
      _t('Política de privacidade', 'Privacy policy', 'Política de privacidad');
  String get retry => _t('Tentar de novo', 'Try again', 'Intentar de nuevo');
  String get cancel => _t('Cancelar', 'Cancel', 'Cancelar');

  String error(AgeError e) => switch (e) {
    AgeError.invalidDate => _t(
      'Essa data não é válida. Confira dia, mês e ano.',
      'That date is not valid. Check day, month and year.',
      'Esa fecha no es válida. Revisa día, mes y año.',
    ),
    AgeError.needsSupport => _t(
      'Essa data já foi informada e não pode ser alterada por aqui. Fale com o suporte.',
      'A date was already provided and cannot be changed here. Please contact support.',
      'Esa fecha ya fue informada y no se puede cambiar aquí. Habla con soporte.',
    ),
    AgeError.invalidEmail => _t(
      'Digite um e-mail válido.',
      'Enter a valid e-mail.',
      'Escribe un correo válido.',
    ),
    AgeError.sameEmail => _t(
      'O e-mail do responsável precisa ser diferente do seu.',
      'The guardian\'s e-mail must be different from yours.',
      'El correo del responsable debe ser distinto del tuyo.',
    ),
    AgeError.tooMany => _t(
      'Muitos pedidos em pouco tempo. Aguarde alguns minutos e tente de novo.',
      'Too many requests in a short time. Wait a few minutes and try again.',
      'Demasiadas solicitudes en poco tiempo. Espera unos minutos e intenta de nuevo.',
    ),
    AgeError.notApplicable => _t(
      'Este pedido não é necessário para a sua conta.',
      'This request is not needed for your account.',
      'Esta solicitud no es necesaria para tu cuenta.',
    ),
    AgeError.mailUnavailable => _t(
      'Não conseguimos enviar o e-mail agora. Tente novamente mais tarde.',
      'We could not send the e-mail right now. Please try again later.',
      'No pudimos enviar el correo ahora. Intenta de nuevo más tarde.',
    ),
    AgeError.platformMismatch => _t(
      'Sua loja de apps informa uma faixa de idade diferente da data digitada. Se a data estiver correta, toque em Continuar de novo.',
      'Your app store reports a different age range than the date you entered. If the date is correct, tap Continue again.',
      'Tu tienda de apps informa un rango de edad distinto de la fecha escrita. Si la fecha es correcta, toca Continuar de nuevo.',
    ),
    AgeError.network => _t(
      'Sem conexão com a internet. Conecte-se e tente novamente.',
      'No internet connection. Connect and try again.',
      'Sin conexión a internet. Conéctate e intenta de nuevo.',
    ),
    AgeError.generic => _t(
      'Não foi possível concluir. Tente novamente.',
      'Could not complete. Please try again.',
      'No se pudo completar. Intenta de nuevo.',
    ),
  };

  // ---- Tela de idade ----
  String get ageTitle => _t(
    'Sua data de nascimento',
    'Your date of birth',
    'Tu fecha de nacimiento',
  );
  String get ageIntro => _t(
    'Usamos a data de nascimento só para adequar o app a você. Pessoas menores de idade podem usar o Aprovaura com a autorização de um responsável.',
    'We use your date of birth only to adapt the app to you. Minors can use Aprovaura with a guardian\'s authorization.',
    'Usamos la fecha de nacimiento solo para adecuar la app a ti. Los menores de edad pueden usar Aprovaura con la autorización de un responsable.',
  );
  String get day => _t('Dia', 'Day', 'Día');
  String get month => _t('Mês', 'Month', 'Mes');
  String get year => _t('Ano', 'Year', 'Año');
  List<String> get months => switch (language) {
    AppLanguage.portuguese => const [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ],
    AppLanguage.english => const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ],
    AppLanguage.spanish => const [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ],
  };
  String get continueLabel => _t('Continuar', 'Continue', 'Continuar');

  // ---- Pedido ao responsável ----
  String get requestTitle => _t(
    'Autorização de um responsável',
    'A guardian\'s authorization',
    'Autorización de un responsable',
  );
  String get requestIntro => _t(
    'Para usar o Aprovaura, um responsável precisa autorizar. Informe o e-mail dele: enviaremos um link para que ele leia e decida. Seu acesso fica em espera até lá.',
    'To use Aprovaura, a guardian needs to authorize it. Enter their e-mail: we will send a link so they can read and decide. Your access stays on hold until then.',
    'Para usar Aprovaura, un responsable debe autorizarlo. Indica su correo: enviaremos un enlace para que lo lea y decida. Tu acceso queda en espera hasta entonces.',
  );
  String get shareIntro => _t(
    'Compartilhar seu desempenho com o professor depende da autorização de um responsável. Informe o e-mail dele: enviaremos um link para ele decidir.',
    'Sharing your performance with your teacher depends on a guardian\'s authorization. Enter their e-mail: we will send a link so they can decide.',
    'Compartir tu desempeño con tu profesor depende de la autorización de un responsable. Indica su correo: enviaremos un enlace para que decida.',
  );
  String get guardianEmailHint => _t(
    'E-mail do responsável',
    'Guardian\'s e-mail',
    'Correo del responsable',
  );
  String get aiGuardianIntro => _t(
    'Para corrigir sua redação com inteligência artificial, um responsável precisa autorizar. Informe o e-mail dele: enviaremos um link para ele decidir. Sua redação continua salva.',
    'To mark your essay with artificial intelligence, a guardian must authorize it. Enter their e-mail: we will send a link so they can decide. Your essay stays saved.',
    'Para corregir tu redacción con inteligencia artificial, un responsable debe autorizarlo. Indica su correo: enviaremos un enlace para que decida. Tu redacción sigue guardada.',
  );

  String get wantShareLabel => _t(
    'Também autorizar compartilhar meu desempenho com meu professor',
    'Also authorize sharing my performance with my teacher',
    'También autorizar compartir mi desempeño con mi profesor',
  );
  String get send => _t('Enviar pedido', 'Send request', 'Enviar solicitud');
  String get resend =>
      _t('Enviar novo pedido', 'Send a new request', 'Enviar nueva solicitud');
  String get sentOk => _t(
    'Pedido enviado. Peça ao responsável para abrir o e-mail.',
    'Request sent. Ask your guardian to open the e-mail.',
    'Solicitud enviada. Pide al responsable que abra el correo.',
  );
  String waiting(String until) => _t(
    'Aguardando o responsável. O link vale até $until.',
    'Waiting for your guardian. The link is valid until $until.',
    'Esperando al responsable. El enlace vale hasta $until.',
  );
  String get expiredRequest => _t(
    'O último pedido venceu. Envie um novo.',
    'The last request expired. Send a new one.',
    'La última solicitud venció. Envía una nueva.',
  );
  String get checkAgain => _t(
    'Já foi autorizado? Atualizar',
    'Already authorized? Refresh',
    '¿Ya fue autorizado? Actualizar',
  );

  // ---- Minha conta ----
  String get accountTitle => _t(
    'Autorização do responsável',
    'Guardian authorization',
    'Autorización del responsable',
  );
  String get useScope =>
      _t('Usar o aplicativo', 'Using the app', 'Usar la aplicación');
  String get shareScope => _t(
    'Compartilhar desempenho com o professor',
    'Sharing performance with the teacher',
    'Compartir desempeño con el profesor',
  );
  String get granted => _t('Autorizado', 'Authorized', 'Autorizado');
  String get notGranted =>
      _t('Não autorizado', 'Not authorized', 'No autorizado');
  String get pending => _t('Aguardando', 'Waiting', 'En espera');
  String get askGuardian =>
      _t('Pedir autorização', 'Ask for authorization', 'Pedir autorización');
  String get shareNeedsGuardian => _t(
    'Depende da autorização do responsável.',
    'Depends on your guardian\'s authorization.',
    'Depende de la autorización del responsable.',
  );

  String get aiScope => _t(
    'Correção de redação por IA',
    'AI essay marking',
    'Corrección de redacción con IA',
  );

  // ---- Página pública do responsável ----
  String get portalTitle => _t(
    'Autorização do responsável',
    'Guardian authorization',
    'Autorización del responsable',
  );
  String get loading => _t('Carregando…', 'Loading…', 'Cargando…');
  String get invalidLink => _t(
    'Este link não é válido. Peça um novo pedido pelo app.',
    'This link is not valid. Ask for a new request in the app.',
    'Este enlace no es válido. Pide una nueva solicitud en la app.',
  );
  String get expiredLink => _t(
    'Este link venceu. Peça um novo pedido pelo app.',
    'This link has expired. Ask for a new request in the app.',
    'Este enlace venció. Pide una nueva solicitud en la app.',
  );
  String requestFrom(String name, String email) => _t(
    '${name.isEmpty ? 'Uma pessoa' : name} (conta $email) pediu a sua autorização para usar o Aprovaura, um app de estudos para concursos e vestibulares.',
    '${name.isEmpty ? 'Someone' : name} (account $email) asked for your authorization to use Aprovaura, a study app for exams.',
    '${name.isEmpty ? 'Una persona' : name} (cuenta $email) pidió tu autorización para usar Aprovaura, una app de estudios para exámenes.',
  );
  String get whatWeHandle => _t(
    'O app trata nome, usuário, e-mail, data de nascimento e dados de estudo (respostas, desempenho). Não há anúncios nem venda de dados. Você pode revogar cada autorização ou excluir a conta a qualquer momento por este mesmo link.',
    'The app handles name, username, e-mail, date of birth and study data (answers, performance). There are no ads and no data is sold. You can revoke each authorization or delete the account at any time through this same link.',
    'La app trata nombre, usuario, correo, fecha de nacimiento y datos de estudio (respuestas, desempeño). No hay anuncios ni venta de datos. Puedes revocar cada autorización o eliminar la cuenta en cualquier momento con este mismo enlace.',
  );
  String get declaration => _t(
    'Declaro que sou maior de 18 anos e responsável legal por esta pessoa.',
    'I declare that I am over 18 and the legal guardian of this person.',
    'Declaro que soy mayor de 18 años y responsable legal de esta persona.',
  );
  String get useOption => _t(
    'Autorizo esta pessoa a usar o aplicativo.',
    'I authorize this person to use the app.',
    'Autorizo a esta persona a usar la aplicación.',
  );
  String get shareOption => _t(
    'Autorizo compartilhar o desempenho de estudo desta pessoa com o professor dela (opcional).',
    'I authorize sharing this person\'s study performance with their teacher (optional).',
    'Autorizo compartir el desempeño de estudio de esta persona con su profesor (opcional).',
  );
  String get aiBoxTitle =>
      _t('IA de correção', 'AI marking', 'IA de corrección');
  String get aiOption => _t(
    'Autorizo enviar as redações desta pessoa a um provedor externo de inteligência artificial, só para gerar a correção.',
    'I authorize sending this person\'s essays to an external artificial intelligence provider, only to produce the marking.',
    'Autorizo enviar las redacciones de esta persona a un proveedor externo de inteligencia artificial, solo para generar la corrección.',
  );
  String get aiSeparateNote => _t(
    'Esta autorização é separada do uso do aplicativo e do compartilhamento com o professor: você pode dar uma e negar as outras, e revogar quando quiser.',
    'This authorization is separate from using the app and from sharing with the teacher: you can grant one and deny the others, and revoke at any time.',
    'Esta autorización es independiente del uso de la aplicación y de compartir con el profesor: puedes dar una y negar las otras, y revocar cuando quieras.',
  );
  String get shareRequested => _t(
    'A pessoa pediu também esta autorização.',
    'The person also asked for this authorization.',
    'La persona también pidió esta autorización.',
  );
  String get authorize => _t('Autorizar', 'Authorize', 'Autorizar');
  String get grantedTitle => _t(
    'Autorização registrada',
    'Authorization recorded',
    'Autorización registrada',
  );
  String get manageHint => _t(
    'Você pode mudar cada autorização quando quiser, por este link.',
    'You can change each authorization whenever you want, through this link.',
    'Puedes cambiar cada autorización cuando quieras, con este enlace.',
  );
  String get revoke => _t('Revogar', 'Revoke', 'Revocar');
  String get grantAgain => _t('Autorizar', 'Authorize', 'Autorizar');
  String get deleteAccount =>
      _t('Excluir a conta', 'Delete the account', 'Eliminar la cuenta');
  String get deleteTitle =>
      _t('Excluir a conta?', 'Delete the account?', '¿Eliminar la cuenta?');
  String get deleteBody1 => _t(
    'A conta e os dados de estudo desta pessoa serão apagados.',
    'This person\'s account and study data will be erased.',
    'La cuenta y los datos de estudio de esta persona serán eliminados.',
  );
  String get deleteTitle2 =>
      _t('Última confirmação', 'Final confirmation', 'Última confirmación');
  String get deleteBody2 => _t(
    'Isto não pode ser desfeito. Excluir definitivamente?',
    'This cannot be undone. Delete permanently?',
    'Esto no se puede deshacer. ¿Eliminar definitivamente?',
  );
  String get deleteContinue => _t('Continuar', 'Continue', 'Continuar');
  String get deleteConfirm => _t(
    'Excluir definitivamente',
    'Delete permanently',
    'Eliminar definitivamente',
  );
  String get deletedDone => _t(
    'A conta foi excluída. Você pode fechar esta página.',
    'The account was deleted. You can close this page.',
    'La cuenta fue eliminada. Puedes cerrar esta página.',
  );
  String portalError(String code) => switch (code) {
    'already_used' => _t(
      'Esta autorização já foi registrada. Atualizamos a página.',
      'This authorization was already recorded. We refreshed the page.',
      'Esta autorización ya fue registrada. Actualizamos la página.',
    ),
    'expired' => expiredLink,
    'invalid' => invalidLink,
    'declaration_required' => _t(
      'Marque a declaração para continuar.',
      'Check the declaration to continue.',
      'Marca la declaración para continuar.',
    ),
    'network' => error(AgeError.network),
    _ => error(AgeError.generic),
  };
}
