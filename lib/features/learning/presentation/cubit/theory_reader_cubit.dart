import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';

sealed class TheoryReaderState extends Equatable {
  const TheoryReaderState();

  @override
  List<Object?> get props => [];
}

class TheoryReaderLoading extends TheoryReaderState {
  const TheoryReaderLoading();
}

class TheoryReaderLoaded extends TheoryReaderState {
  const TheoryReaderLoaded(
    this.sheet, {
    this.offlineReason,
    this.readProgress = 0,
    this.actionError,
  });

  final TheorySheet sheet;

  /// Cópia salva porque o servidor não respondeu.
  final LearningErrorKind? offlineReason;

  /// Maior ponto já lido da ficha, 0..1.
  final double readProgress;

  /// Falha da última ação (favoritar/marcar lida), já revertida.
  final LearningErrorKind? actionError;

  TheoryReaderLoaded copyWith({
    TheorySheet? sheet,
    double? readProgress,
    LearningErrorKind? actionError,
  }) => TheoryReaderLoaded(
    sheet ?? this.sheet,
    offlineReason: offlineReason,
    readProgress: readProgress ?? this.readProgress,
    actionError: actionError,
  );

  @override
  List<Object?> get props => [sheet, offlineReason, readProgress, actionError];
}

class TheoryReaderError extends TheoryReaderState {
  const TheoryReaderError(this.kind);

  final LearningErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

class TheoryReaderCubit extends Cubit<TheoryReaderState> {
  TheoryReaderCubit(this._repository, {required this.slug})
    : super(const TheoryReaderLoading()) {
    load();
  }

  final LearningRepository _repository;
  final String slug;
  bool _marking = false;
  bool _favoriting = false;

  Future<void> load() async {
    final cached = await _repository.cachedSheet(slug);
    if (isClosed) return;
    emit(
      cached == null ? const TheoryReaderLoading() : TheoryReaderLoaded(cached),
    );
    final result = await _repository.getSheet(slug);
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        emit(TheoryReaderLoaded(data));
        if (!data.summary.isRead) {
          unawaited(_repository.touchSheet(data.summary.id));
        }
      case Error(:final failure):
        final kind = LearningErrorKind.from(failure);
        emit(
          cached != null
              ? TheoryReaderLoaded(cached, offlineReason: kind)
              : TheoryReaderError(kind),
        );
    }
  }

  static TheorySheet _with(TheorySheet s, TheorySheetSummary summary) =>
      TheorySheet(
        summary: summary,
        bodyMd: s.bodyMd,
        nodeTitle: s.nodeTitle,
        references: s.references,
        referenceDate: s.referenceDate,
        expiresAt: s.expiresAt,
        previousSlug: s.previousSlug,
        nextSlug: s.nextSlug,
        questionCount: s.questionCount,
        requestedLocaleServed: s.requestedLocaleServed,
      );

  /// Chamado pela tela ao rolar (0..1). Só guarda o maior valor: abrir ou
  /// rolar nunca conclui a ficha, quem conclui é [markRead] (ação do aluno).
  void updateReadProgress(double value) {
    final s = state;
    if (s is! TheoryReaderLoaded) return;
    final v = value.clamp(0.0, 1.0);
    if (v - s.readProgress >= 0.05) {
      emit(s.copyWith(readProgress: v));
      if (!s.sheet.summary.isRead) {
        unawaited(_repository.touchSheet(s.sheet.summary.id, progress: v));
      }
    }
  }

  Future<void> markRead() async {
    final s = state;
    if (s is! TheoryReaderLoaded || s.sheet.summary.isRead || _marking) return;
    _marking = true;
    emit(
      s.copyWith(sheet: _with(s.sheet, s.sheet.summary.copyWith(isRead: true))),
    );
    final result = await _repository.markSheetRead(s.sheet.summary.id);
    _marking = false;
    if (isClosed) return;
    if (result case Error(:final failure)) {
      _rollback(isRead: false, failure: failure);
    }
  }

  Future<void> toggleFavorite() async {
    final s = state;
    if (s is! TheoryReaderLoaded || _favoriting) return;
    final previous = s.sheet.summary.isFavorite;
    _favoriting = true;
    emit(
      s.copyWith(
        sheet: _with(s.sheet, s.sheet.summary.copyWith(isFavorite: !previous)),
      ),
    );
    final result = await _repository.setSheetFavorite(
      s.sheet.summary.id,
      value: !previous,
    );
    _favoriting = false;
    if (isClosed) return;
    if (result case Error(:final failure)) {
      _rollback(isFavorite: previous, failure: failure);
    }
  }

  // Reverte só o campo que falhou, sobre o estado atual (a outra ação pode
  // ter mudado enquanto isto estava em voo).
  void _rollback({bool? isRead, bool? isFavorite, required Failure failure}) {
    final s = state;
    if (s is! TheoryReaderLoaded) return;
    emit(
      s.copyWith(
        sheet: _with(
          s.sheet,
          s.sheet.summary.copyWith(isRead: isRead, isFavorite: isFavorite),
        ),
        actionError: LearningErrorKind.from(failure),
      ),
    );
  }
}
