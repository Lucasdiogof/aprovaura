import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';

class ProfileStrings {
  const ProfileStrings(this.language);

  final AppLanguage language;

  String get profilePageTitle => switch (language) {
    AppLanguage.portuguese => 'Perfil',
    AppLanguage.english => 'Profile',
    AppLanguage.spanish => 'Perfil',
  };

  String get photoTitle => switch (language) {
    AppLanguage.portuguese => 'Foto de perfil',
    AppLanguage.english => 'Profile photo',
    AppLanguage.spanish => 'Foto de perfil',
  };

  String get photoAdd => switch (language) {
    AppLanguage.portuguese => 'Adicionar foto de perfil',
    AppLanguage.english => 'Add profile photo',
    AppLanguage.spanish => 'Agregar foto de perfil',
  };

  String get photoDescription => switch (language) {
    AppLanguage.portuguese => 'A sua foto aparece só para você.',
    AppLanguage.english => 'Your photo is shown only to you.',
    AppLanguage.spanish => 'Tu foto solo se te muestra a ti.',
  };

  String get photoChange => switch (language) {
    AppLanguage.portuguese => 'Escolher outra foto',
    AppLanguage.english => 'Choose another photo',
    AppLanguage.spanish => 'Elegir otra foto',
  };

  String get photoRemove => switch (language) {
    AppLanguage.portuguese => 'Remover foto',
    AppLanguage.english => 'Remove photo',
    AppLanguage.spanish => 'Quitar foto',
  };

  String get photoInvalid => switch (language) {
    AppLanguage.portuguese =>
      'Não deu para usar essa imagem. Escolha outra foto.',
    AppLanguage.english =>
      'That image could not be used. Choose another photo.',
    AppLanguage.spanish => 'No se pudo usar esa imagen. Elige otra foto.',
  };

  String get photoSaveFailed => switch (language) {
    AppLanguage.portuguese =>
      'Não foi possível salvar a foto. Verifique sua conexão e tente de novo.',
    AppLanguage.english =>
      'Could not save the photo. Check your connection and try again.',
    AppLanguage.spanish =>
      'No se pudo guardar la foto. Revisa tu conexión e inténtalo de nuevo.',
  };

  String get notInformedLabel => switch (language) {
    AppLanguage.portuguese => 'Não informado',
    AppLanguage.english => 'Not informed',
    AppLanguage.spanish => 'No informado',
  };

  // Shown in place of the name specifically when it's empty -- unlike
  // notInformedLabel (goal, subjects), a blank name up top reads like the
  // profile is broken, not just "no preference set yet".
  String get namePlaceholder => switch (language) {
    AppLanguage.portuguese => 'Estudante',
    AppLanguage.english => 'Student',
    AppLanguage.spanish => 'Estudiante',
  };

  String get streakStatLabel => switch (language) {
    AppLanguage.portuguese => 'dias seguidos',
    AppLanguage.english => 'day streak',
    AppLanguage.spanish => 'días seguidos',
  };

  String get questionsStatLabel => switch (language) {
    AppLanguage.portuguese => 'questões',
    AppLanguage.english => 'questions',
    AppLanguage.spanish => 'preguntas',
  };

  String get accuracyStatLabel => switch (language) {
    AppLanguage.portuguese => 'de acerto',
    AppLanguage.english => 'accuracy',
    AppLanguage.spanish => 'de aciertos',
  };

  String get goalRowLabel => switch (language) {
    AppLanguage.portuguese => 'Meu objetivo',
    AppLanguage.english => 'My goal',
    AppLanguage.spanish => 'Mi objetivo',
  };

  String get myAccountRowLabel => switch (language) {
    AppLanguage.portuguese => 'Minha conta',
    AppLanguage.english => 'My account',
    AppLanguage.spanish => 'Mi cuenta',
  };

  String get settingsRowLabel => switch (language) {
    AppLanguage.portuguese => 'Configurações',
    AppLanguage.english => 'Settings',
    AppLanguage.spanish => 'Configuración',
  };

  String get signOutButtonLabel => switch (language) {
    AppLanguage.portuguese => 'Sair',
    AppLanguage.english => 'Sign out',
    AppLanguage.spanish => 'Cerrar sesión',
  };

  String get accountSectionLabel => switch (language) {
    AppLanguage.portuguese => 'Conta',
    AppLanguage.english => 'Account',
    AppLanguage.spanish => 'Cuenta',
  };

  /// What is behind the row, so the list answers itself without being
  /// opened.
  String get myAccountRowSubtitle => switch (language) {
    AppLanguage.portuguese => 'Nome, usuário e e-mail',
    AppLanguage.english => 'Name, username and email',
    AppLanguage.spanish => 'Nombre, usuario y correo electrónico',
  };

  String get settingsRowSubtitle => switch (language) {
    AppLanguage.portuguese => 'Conta, assinatura, tema e idioma',
    AppLanguage.english => 'Account, subscription, theme and language',
    AppLanguage.spanish => 'Cuenta, suscripción, tema e idioma',
  };

  String get signOutConfirmTitle => switch (language) {
    AppLanguage.portuguese => 'Sair da sua conta?',
    AppLanguage.english => 'Sign out of your account?',
    AppLanguage.spanish => '¿Cerrar sesión de tu cuenta?',
  };

  /// Says what signing out is *not*, because it sits next to a row that
  /// does exactly that and cannot be undone.
  String get signOutConfirmDescription => switch (language) {
    AppLanguage.portuguese =>
      'Seu progresso continua salvo. Você vai precisar entrar de novo para '
          'voltar a estudar.',
    AppLanguage.english =>
      'Your progress stays saved. You will need to sign in again to keep '
          'studying.',
    AppLanguage.spanish =>
      'Tu progreso sigue guardado. Deberás iniciar sesión de nuevo para '
          'seguir estudiando.',
  };

  String get signOutConfirmButton => switch (language) {
    AppLanguage.portuguese => 'Sair',
    AppLanguage.english => 'Sign out',
    AppLanguage.spanish => 'Cerrar sesión',
  };

  /// Shown on the blocking overlay while [AuthCubit.signOut] is running.
  String get signingOutMessage => switch (language) {
    AppLanguage.portuguese => 'Saindo...',
    AppLanguage.english => 'Signing out...',
    AppLanguage.spanish => 'Cerrando sesión...',
  };

  String get signOutFailedMessage => switch (language) {
    AppLanguage.portuguese =>
      'Não deu para sair agora. Tente novamente em instantes.',
    AppLanguage.english =>
      "Couldn't sign out right now. Please try again shortly.",
    AppLanguage.spanish =>
      'No se pudo cerrar sesión ahora. Intenta de nuevo en unos momentos.',
  };

  String get myAccountPageTitle => switch (language) {
    AppLanguage.portuguese => 'Minha conta',
    AppLanguage.english => 'My account',
    AppLanguage.spanish => 'Mi cuenta',
  };

  String get myAccountPageSubtitle => switch (language) {
    AppLanguage.portuguese => 'Atualize seus dados',
    AppLanguage.english => 'Update your details',
    AppLanguage.spanish => 'Actualiza tus datos',
  };

  String get nameHint => switch (language) {
    AppLanguage.portuguese => 'Nome completo',
    AppLanguage.english => 'Full name',
    AppLanguage.spanish => 'Nombre completo',
  };

  String get nameRequired => switch (language) {
    AppLanguage.portuguese => 'Informe seu nome.',
    AppLanguage.english => 'Enter your name.',
    AppLanguage.spanish => 'Ingresa tu nombre.',
  };

  String get usernameHint => switch (language) {
    AppLanguage.portuguese => 'Nome de usuário',
    AppLanguage.english => 'Username',
    AppLanguage.spanish => 'Nombre de usuario',
  };

  String get saveButtonLabel => switch (language) {
    AppLanguage.portuguese => 'Salvar',
    AppLanguage.english => 'Save',
    AppLanguage.spanish => 'Guardar',
  };

  String get deleteAccountRowLabel => switch (language) {
    AppLanguage.portuguese => 'Excluir minha conta',
    AppLanguage.english => 'Delete my account',
    AppLanguage.spanish => 'Eliminar mi cuenta',
  };

  String get deleteAccountConfirmTitle => switch (language) {
    AppLanguage.portuguese => 'Excluir sua conta?',
    AppLanguage.english => 'Delete your account?',
    AppLanguage.spanish => '¿Eliminar tu cuenta?',
  };

  String get deleteAccountConfirmDescription => switch (language) {
    AppLanguage.portuguese =>
      'Todos os seus dados, progresso, favoritos e histórico serão '
          'permanentemente removidos. Essa ação não pode ser desfeita. '
          'Atenção: excluir a conta NÃO cancela uma assinatura feita pela '
          'Apple, pelo Google Play ou pelo Mercado Pago. Cancele-a antes, '
          'nos ajustes da loja, para não continuar sendo cobrado(a).',
    AppLanguage.english =>
      'All your data, progress, favorites and history will be permanently '
          'removed. This action cannot be undone. Note: deleting the account '
          'does NOT cancel a subscription made through Apple, Google Play or '
          'Mercado Pago. Cancel it first in the store settings to avoid '
          'further charges.',
    AppLanguage.spanish =>
      'Todos tus datos, progreso, favoritos e historial se eliminarán '
          'permanentemente. Esta acción no se puede deshacer. Atención: '
          'eliminar la cuenta NO cancela una suscripción hecha con Apple, '
          'Google Play o Mercado Pago. Cancélala antes en los ajustes de la '
          'tienda para no seguir pagando.',
  };

  String get deleteAccountConfirmButton => switch (language) {
    AppLanguage.portuguese => 'Excluir conta',
    AppLanguage.english => 'Delete account',
    AppLanguage.spanish => 'Eliminar cuenta',
  };

  /// Shown on the blocking overlay while the account is being deleted.
  String get deletingAccountMessage => switch (language) {
    AppLanguage.portuguese => 'Excluindo conta...',
    AppLanguage.english => 'Deleting account...',
    AppLanguage.spanish => 'Eliminando cuenta...',
  };

  String get cancelButtonLabel => switch (language) {
    AppLanguage.portuguese => 'Cancelar',
    AppLanguage.english => 'Cancel',
    AppLanguage.spanish => 'Cancelar',
  };

  String get deleteAccountFailedMessage => switch (language) {
    AppLanguage.portuguese =>
      'Não deu para excluir sua conta agora. Tente novamente em instantes.',
    AppLanguage.english =>
      "Couldn't delete your account right now. Please try again shortly.",
    AppLanguage.spanish =>
      'No se pudo eliminar tu cuenta ahora. Intenta de nuevo en unos '
          'momentos.',
  };

  String get settingsPageTitle => switch (language) {
    AppLanguage.portuguese => 'Configurações',
    AppLanguage.english => 'Settings',
    AppLanguage.spanish => 'Configuración',
  };

  String get settingsPageSubtitle => switch (language) {
    AppLanguage.portuguese => 'Conta, aparência e idioma',
    AppLanguage.english => 'Account, appearance and language',
    AppLanguage.spanish => 'Cuenta, apariencia e idioma',
  };

  String get themeRowLabel => switch (language) {
    AppLanguage.portuguese => 'Tema',
    AppLanguage.english => 'Theme',
    AppLanguage.spanish => 'Tema',
  };

  String get languageRowLabel => switch (language) {
    AppLanguage.portuguese => 'Idioma',
    AppLanguage.english => 'Language',
    AppLanguage.spanish => 'Idioma',
  };

  String get appearanceSectionLabel => switch (language) {
    AppLanguage.portuguese => 'Aparência',
    AppLanguage.english => 'Appearance',
    AppLanguage.spanish => 'Apariencia',
  };

  String get languageSectionLabel => switch (language) {
    AppLanguage.portuguese => 'Idioma',
    AppLanguage.english => 'Language',
    AppLanguage.spanish => 'Idioma',
  };

  String get aboutSectionLabel => switch (language) {
    AppLanguage.portuguese => 'Sobre',
    AppLanguage.english => 'About',
    AppLanguage.spanish => 'Acerca de',
  };

  String get aboutRowLabel => switch (language) {
    AppLanguage.portuguese => 'Sobre o AprovAura',
    AppLanguage.english => 'About AprovAura',
    AppLanguage.spanish => 'Acerca de AprovAura',
  };

  String get aboutPageTitle => switch (language) {
    AppLanguage.portuguese => 'Sobre o AprovAura',
    AppLanguage.english => 'About AprovAura',
    AppLanguage.spanish => 'Acerca de AprovAura',
  };

  String get aboutAppDescription => switch (language) {
    AppLanguage.portuguese =>
      'Estude. Acerte. Ganhe Aura. Um app de estudos gamificado para o ENEM, '
          'vestibulares e concursos — cada acerto vira Aura, a sua pontuação.',
    AppLanguage.english =>
      'Study. Get it right. Earn Aura. A gamified study app for the ENEM, '
          'university entrance exams and civil service exams — every right '
          'answer turns into Aura, your score.',
    AppLanguage.spanish =>
      'Estudia. Acierta. Gana Aura. Una app de estudio gamificada para el '
          'ENEM, exámenes de admisión y oposiciones — cada acierto se '
          'convierte en Aura, tu puntuación.',
  };

  String get privacyPolicyRowLabel => switch (language) {
    AppLanguage.portuguese => 'Política de Privacidade',
    AppLanguage.english => 'Privacy Policy',
    AppLanguage.spanish => 'Política de Privacidad',
  };

  String get versionRowLabel => switch (language) {
    AppLanguage.portuguese => 'Versão do app',
    AppLanguage.english => 'App version',
    AppLanguage.spanish => 'Versión de la app',
  };

  String get themePageTitle => switch (language) {
    AppLanguage.portuguese => 'Tema',
    AppLanguage.english => 'Theme',
    AppLanguage.spanish => 'Tema',
  };

  String get themePageSubtitle => switch (language) {
    AppLanguage.portuguese => 'Escolha a aparência do app',
    AppLanguage.english => 'Choose the app appearance',
    AppLanguage.spanish => 'Elige la apariencia de la app',
  };

  String themeOptionDescription(ThemeMode mode) => switch (mode) {
    ThemeMode.system => switch (language) {
      AppLanguage.portuguese => 'Segue a configuração do seu aparelho',
      AppLanguage.english => 'Follows your device settings',
      AppLanguage.spanish => 'Sigue la configuración de tu dispositivo',
    },
    ThemeMode.light => switch (language) {
      AppLanguage.portuguese => 'Fundo claro em todas as telas',
      AppLanguage.english => 'Light background on every screen',
      AppLanguage.spanish => 'Fondo claro en todas las pantallas',
    },
    ThemeMode.dark => switch (language) {
      AppLanguage.portuguese => 'Fundo escuro em todas as telas',
      AppLanguage.english => 'Dark background on every screen',
      AppLanguage.spanish => 'Fondo oscuro en todas las pantallas',
    },
  };

  String get themeToggleTapForDark => switch (language) {
    AppLanguage.portuguese => 'Toque para ficar escuro',
    AppLanguage.english => 'Tap to go dark',
    AppLanguage.spanish => 'Toca para oscurecer',
  };

  String get themeToggleTapForLight => switch (language) {
    AppLanguage.portuguese => 'Toque para ficar claro',
    AppLanguage.english => 'Tap for daylight',
    AppLanguage.spanish => 'Toca para aclarar',
  };

  String get languagePageTitle => switch (language) {
    AppLanguage.portuguese => 'Idioma',
    AppLanguage.english => 'Language',
    AppLanguage.spanish => 'Idioma',
  };

  String get languagePageSubtitle => switch (language) {
    AppLanguage.portuguese => 'Escolha o idioma do app',
    AppLanguage.english => 'Choose the app language',
    AppLanguage.spanish => 'Elige el idioma de la app',
  };

  String languageOptionDescription(AppLanguage option) => switch (option) {
    AppLanguage.portuguese => switch (language) {
      AppLanguage.portuguese => 'Textos do app em português',
      AppLanguage.english => 'App text in Portuguese',
      AppLanguage.spanish => 'Textos de la app en portugués',
    },
    AppLanguage.english => switch (language) {
      AppLanguage.portuguese => 'Textos do app em inglês',
      AppLanguage.english => 'App text in English',
      AppLanguage.spanish => 'Textos de la app en inglés',
    },
    AppLanguage.spanish => switch (language) {
      AppLanguage.portuguese => 'Textos do app em espanhol',
      AppLanguage.english => 'App text in Spanish',
      AppLanguage.spanish => 'Textos de la app en español',
    },
  };

  String get goalPageTitle => switch (language) {
    AppLanguage.portuguese => 'Meu objetivo',
    AppLanguage.english => 'My goal',
    AppLanguage.spanish => 'Mi objetivo',
  };

  String levelLabel(int level) => switch (language) {
    AppLanguage.portuguese => 'Nível $level',
    AppLanguage.english => 'Level $level',
    AppLanguage.spanish => 'Nivel $level',
  };

  String auraTotal(int total) => switch (language) {
    AppLanguage.portuguese => '$total Aura no total',
    AppLanguage.english => '$total Aura in total',
    AppLanguage.spanish => '$total Aura en total',
  };

  String auraToNextLevel(
    int current,
    int total,
    int nextLevel,
  ) => switch (language) {
    AppLanguage.portuguese => '$current / $total Aura para o nível $nextLevel',
    AppLanguage.english => '$current / $total Aura to level $nextLevel',
    AppLanguage.spanish => '$current / $total Aura para el nivel $nextLevel',
  };
}
