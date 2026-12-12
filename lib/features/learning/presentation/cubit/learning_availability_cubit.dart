import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';

/// Uma só consulta de disponibilidade por conta+objetivo, compartilhada pela
/// matéria, pelo botão de teoria de cada tópico e pela Home: chamadas
/// simultâneas viram uma; respostas valem [minInterval] antes de revalidar.
/// As respostas ficam por [LearningRepository.availabilityScope], então trocar
/// de conta, sair ou trocar de objetivo nunca reaproveita a resposta de outro.
class LearningAvailabilityStore {
  LearningAvailabilityStore._(this._repository);

  static final _stores = Expando<LearningAvailabilityStore>();

  /// Store único por repositório (o do app é singleton).
  factory LearningAvailabilityStore.of(LearningRepository repository) =>
      _stores[repository] ??= LearningAvailabilityStore._(repository);

  /// Voltar para a tela revalida no máximo uma vez neste intervalo.
  static const minInterval = Duration(seconds: 30);

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  final LearningRepository _repository;
  final _answers = <String, (Result<LearningAvailability>, DateTime)>{};
  final _pending = <String, Future<Result<LearningAvailability>>>{};

  String get _scope => _repository.availabilityScope() ?? '';

  /// Melhor resposta conhecida sem esperar: a da sessão ou a cópia salva.
  LearningAvailability? peek() => switch (_answers[_scope]?.$1) {
    Success(:final data) => data,
    _ => _repository.cachedAvailability(),
  };

  Future<Result<LearningAvailability>> fetch() {
    final scope = _scope;
    final last = _answers[scope];
    if (last != null && now().difference(last.$2) < minInterval) {
      return Future.value(last.$1);
    }
    return _pending[scope] ??= _repository
        .availability()
        .then((r) {
          _answers[scope] = (r, now());
          return r;
        })
        // Bloco: devolver o Future removido faria o whenComplete esperar
        // por ele mesmo.
        .whenComplete(() {
          _pending.remove(scope);
        });
  }
}

/// Onde mostrar Teoria e Trilhas. `null` = ainda sem resposta nem cópia
/// salva (primeiro acesso): a tela reserva o espaço das abas. Com cópia,
/// começa nela e só muda se a revalidação trouxer outra coisa. Falha sem
/// nada conhecido, ou demora além de [waitLimit], vira
/// [LearningAvailability.none]: as seções somem em silêncio.
class LearningAvailabilityCubit extends Cubit<LearningAvailability?> {
  LearningAvailabilityCubit(
    LearningRepository repository, {
    Duration waitLimit = const Duration(seconds: 2),
  }) : this._(LearningAvailabilityStore.of(repository), waitLimit);

  LearningAvailabilityCubit._(this._store, Duration waitLimit)
    : super(_store.peek()) {
    // Não segura as questões atrás de uma consulta lenta.
    if (state == null) {
      _wait = Timer(waitLimit, () {
        if (!isClosed && state == null) emit(LearningAvailability.none);
      });
    }
    load();
  }

  final LearningAvailabilityStore _store;
  Timer? _wait;

  Future<void> load() async {
    final result = await _store.fetch();
    if (isClosed) return;
    _wait?.cancel();
    emit(switch (result) {
      Success(:final data) => data,
      Error() => state ?? LearningAvailability.none,
    });
  }

  @override
  Future<void> close() {
    _wait?.cancel();
    return super.close();
  }
}
