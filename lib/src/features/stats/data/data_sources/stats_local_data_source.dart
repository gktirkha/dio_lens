import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/storage/dio_lens_store.dart';
import '../../../request_home/domain/entities/request_list_item_entity.dart';
import '../../../simulation/data/dio_lens_simulation_store.dart';
import 'stats_data_source.dart';

/// [StatsDataSource] over the stored requests. Simulated requests are left
/// out unless the simulation state says to include them. Emits again when
/// either that or the `graphqlErrorsAreFailures` setting changes.
class StatsLocalDataSource implements StatsDataSource {
  /// Creates the data source over the store; [simulations] is null when
  /// simulation is not available.
  StatsLocalDataSource(this._store, {this._simulations});

  final DioLensStore _store;
  final ValueListenable<DioLensSimulationState>? _simulations;

  @override
  bool get graphqlErrorsAreFailures =>
      _store.settings.value.graphqlErrorsAreFailures;

  @override
  Stream<List<RequestListItemEntity>> watchRequests() {
    final simulations = _simulations;
    final settings = _store.settings;
    late final StreamController<List<RequestListItemEntity>> controller;
    StreamSubscription<List<RequestListItemEntity>>? subscription;
    List<RequestListItemEntity>? latest;
    var include = simulations?.value.includeInStats ?? true;
    var errorsAreFailures = graphqlErrorsAreFailures;
    void emit() {
      final requests = latest;
      if (requests == null || controller.isClosed) return;
      controller.add(
        include
            ? requests
            : [
                for (final r in requests)
                  if (r.simulation == null) r,
              ],
      );
    }

    void onSimulations() {
      final value = simulations?.value.includeInStats ?? true;
      if (value == include) return;
      include = value;
      emit();
    }

    void onSettings() {
      if (graphqlErrorsAreFailures == errorsAreFailures) return;
      errorsAreFailures = graphqlErrorsAreFailures;
      emit();
    }

    controller = StreamController(
      onListen: () {
        simulations?.addListener(onSimulations);
        settings.addListener(onSettings);
        subscription = _store.watchRequests().listen((requests) {
          latest = requests;
          emit();
        });
      },
      onCancel: () {
        simulations?.removeListener(onSimulations);
        settings.removeListener(onSettings);
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }
}
