import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/tts/flutter_tts_engine.dart';
import 'package:aura/core/tts/question_speech.dart';
import 'package:aura/core/tts/speech_controller.dart';

/// Alto-falante que lê a questão. Um toque lê, outro interrompe. Para sozinho
/// ao trocar de questão, responder, sair da tela ou ir para segundo plano.
class SpeakQuestionButton extends StatefulWidget {
  const SpeakQuestionButton({
    required this.questionId,
    required this.prompt,
    required this.options,
    required this.language,
    super.key,
    this.answered = false,
    this.correctIndex,
    this.explanation,
    this.controller,
  });

  final String questionId;
  final String prompt;
  final List<String> options;
  final AppLanguage language;

  /// Ao virar true, a leitura para (o gabarito aparece).
  final bool answered;

  /// Gabarito e explicação: só passe depois de o aluno responder; passam a
  /// ser lidos ao final.
  final int? correctIndex;
  final String? explanation;
  final SpeechController? controller;

  @override
  State<SpeakQuestionButton> createState() => _SpeakQuestionButtonState();
}

class _SpeakQuestionButtonState extends State<SpeakQuestionButton>
    with WidgetsBindingObserver {
  late final SpeechController _speech = widget.controller ?? sharedSpeech;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _speech.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tela coberta por outra rota: os tickers dela são desligados.
    if (!TickerMode.of(context)) _stopIfMine(widget.questionId);
  }

  @override
  void didUpdateWidget(SpeakQuestionButton old) {
    super.didUpdateWidget(old);
    if (old.questionId != widget.questionId) _stopIfMine(old.questionId);
    if (widget.answered && !old.answered) _stopIfMine(widget.questionId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stopIfMine(widget.questionId);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _speech.removeListener(_changed);
    _stopIfMine(widget.questionId);
    super.dispose();
  }

  void _stopIfMine(String key) {
    if (_speech.isSpeaking(key)) _speech.stop();
  }

  Future<void> _tap() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final t = _Strings(widget.language);
    final outcome = await _speech.toggle(
      key: widget.questionId,
      text: composeQuestionSpeech(
        prompt: widget.prompt,
        options: widget.options,
        language: widget.language,
        correctIndex: widget.answered ? widget.correctIndex : null,
        explanation: widget.answered ? widget.explanation : null,
      ),
      languageTag: speechLanguageTag(widget.language),
    );
    final message = switch (outcome) {
      SpeakOutcome.unavailable => t.noVoice,
      SpeakOutcome.failed => t.failed,
      _ => null,
    };
    if (message != null && mounted) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox.shrink();
    final t = _Strings(widget.language);
    final speaking = _speech.isSpeaking(widget.questionId);
    return IconButton(
      onPressed: _tap,
      tooltip: speaking ? t.stop : t.listen,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      icon: Icon(
        speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
        color: speaking ? context.colors.primary : context.colors.textSecondary,
      ),
    );
  }
}

class _Strings {
  const _Strings(this.language);
  final AppLanguage language;

  String get listen => switch (language) {
    AppLanguage.portuguese => 'Ouvir a questão',
    AppLanguage.english => 'Listen to the question',
    AppLanguage.spanish => 'Escuchar la pregunta',
  };
  String get stop => switch (language) {
    AppLanguage.portuguese => 'Parar a leitura',
    AppLanguage.english => 'Stop reading',
    AppLanguage.spanish => 'Detener la lectura',
  };
  String get noVoice => switch (language) {
    AppLanguage.portuguese =>
      'Seu aparelho não tem voz em português instalada. Instale uma nas configurações de texto para fala.',
    AppLanguage.english =>
      'Your device has no English voice installed. Install one in the text-to-speech settings.',
    AppLanguage.spanish =>
      'Tu dispositivo no tiene una voz en español instalada. Instala una en los ajustes de texto a voz.',
  };
  String get failed => switch (language) {
    AppLanguage.portuguese => 'Não foi possível ler a questão agora.',
    AppLanguage.english => 'Could not read the question right now.',
    AppLanguage.spanish => 'No se pudo leer la pregunta ahora.',
  };
}
