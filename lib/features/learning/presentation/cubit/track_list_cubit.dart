import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';

sealed class TrackListState extends Equatable {
  const TrackListState();

  @override
  List<Object?> get props => [];
}

class TrackListLoading extends TrackListState {
  const TrackListLoading();
}

class TrackListLoaded extends TrackListState {
  const TrackListLoaded(
    this.tracks, {
    this.offlineReason,
    this.otherTracks = const [],
  });

  final List<LearningTrackSummary> tracks;

  /// Trilhas de outras categorias (só na tela geral), para quem escolheu uma
  /// categoria sem trilhas não achar a lista vazia.
  final List<LearningTrackSummary> otherTracks;

  /// Não nulo quando a recarga falhou e [tracks] é o que já estava na tela.
  final LearningErrorKind? offlineReason;

  @override
  List<Object?> get props => [tracks, offlineReason, otherTracks];
}

class TrackListError extends TrackListState {
  const TrackListError(this.kind);

  final LearningErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// O repositório já devolve a cópia salva da conta quando está sem conexão.
class TrackListCubit extends Cubit<TrackListState> {
  TrackListCubit(this._repository, {this.subject, this._monitor})
    : super(const TrackListLoading()) {
    _monitor?.addListener(_onConnectionChanged);
    load();
  }

  final LearningRepository _repository;
  final String? subject;
  final ConnectionMonitor? _monitor;
  int _requestId = 0;

  void _onConnectionChanged() {
    if (isClosed || !(_monitor?.isOnline ?? false)) return;
    final s = state;
    if (s is TrackListError ||
        (s is TrackListLoaded && s.offlineReason != null)) {
      refresh();
    }
  }

  @override
  Future<void> close() {
    _monitor?.removeListener(_onConnectionChanged);
    return super.close();
  }

  Future<void> load() => _fetch(showLoading: true);

  Future<void> refresh() => _fetch(showLoading: false);

  Future<void> _fetch({required bool showLoading}) async {
    final id = ++_requestId;
    if (showLoading) emit(const TrackListLoading());
    final result = await _repository.listTracks(subject: subject);
    // Tela geral: as outras categorias vêm separadas. Falha aqui não derruba
    // a lista principal.
    final all = subject == null && result is Success
        ? await _repository.listTracks(allCategories: true)
        : null;
    if (isClosed || id != _requestId) return;
    switch (result) {
      case Success(:final data):
        final mine = {for (final t in data) t.id};
        final others = all is Success<List<LearningTrackSummary>>
            ? [
                for (final t in all.data)
                  if (!mine.contains(t.id)) t,
              ]
            : const <LearningTrackSummary>[];
        emit(TrackListLoaded(data, otherTracks: others));
      case Error(:final failure):
        final kind = LearningErrorKind.from(failure);
        emit(switch (state) {
          TrackListLoaded(:final tracks, :final otherTracks) => TrackListLoaded(
            tracks,
            offlineReason: kind,
            otherTracks: otherTracks,
          ),
          _ => TrackListError(kind),
        });
    }
  }
}
