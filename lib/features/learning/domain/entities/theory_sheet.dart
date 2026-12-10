/// Tipo de conteúdo teórico. Valores iguais a `theory_sheets.kind`.
enum TheoryKind {
  ficha,
  resumo,
  exemploResolvido,
  errosComuns;

  static TheoryKind fromWire(String? v) => switch (v) {
    'resumo' => resumo,
    'exemplo_resolvido' => exemploResolvido,
    'erros_comuns' => errosComuns,
    _ => ficha,
  };
}

class TheoryReference {
  const TheoryReference({required this.source, this.citation, this.url});

  final String source;
  final String? citation;
  final String? url;
}

/// Linha de lista (sem corpo).
class TheorySheetSummary {
  const TheorySheetSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.kind,
    required this.catalogNodeId,
    required this.subject,
    required this.readMinutes,
    required this.orderIndex,
    this.level,
    this.nodeTitle,
    this.isRead = false,
    this.isFavorite = false,
  });

  final String id;
  final String slug;
  final String title;
  final TheoryKind kind;
  final String catalogNodeId;
  final String subject;
  final int readMinutes;
  final int orderIndex;
  final String? level;

  /// Título do tópico do catálogo (para agrupar por tópico na matéria).
  final String? nodeTitle;
  final bool isRead;
  final bool isFavorite;

  TheorySheetSummary copyWith({bool? isRead, bool? isFavorite}) =>
      TheorySheetSummary(
        id: id,
        slug: slug,
        title: title,
        kind: kind,
        catalogNodeId: catalogNodeId,
        subject: subject,
        readMinutes: readMinutes,
        orderIndex: orderIndex,
        level: level,
        nodeTitle: nodeTitle,
        isRead: isRead ?? this.isRead,
        isFavorite: isFavorite ?? this.isFavorite,
      );
}

/// Ficha completa. `bodyMd` é Markdown restrito (ver docs/learning/CONTRATOS.md).
class TheorySheet {
  const TheorySheet({
    required this.summary,
    required this.bodyMd,
    required this.nodeTitle,
    this.references = const [],
    this.referenceDate,
    this.expiresAt,
    this.previousSlug,
    this.nextSlug,
    this.questionCount = 0,
    this.requestedLocaleServed = true,
  });

  final TheorySheetSummary summary;
  final String bodyMd;
  final String nodeTitle;
  final List<TheoryReference> references;
  final DateTime? referenceDate;
  final DateTime? expiresAt;
  final String? previousSlug;
  final String? nextSlug;

  /// Questões serváveis do tópico (para o botão "Praticar").
  final int questionCount;

  /// false quando o idioma pedido não existe e veio pt-BR (a UI avisa).
  final bool requestedLocaleServed;
}
