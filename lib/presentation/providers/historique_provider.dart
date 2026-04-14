import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/historique_commande.dart';
import '../../data/s4track_api_service.dart';

enum HistoriqueSource { none, api, local }

class HistoriqueState {
  final bool isLoading;
  final HistoriqueCommande? data;
  final String? errorMessage;
  final bool apiFailedAndUserDeciding;
  final HistoriqueSource source;

  HistoriqueState({
    this.isLoading = false,
    this.data,
    this.errorMessage,
    this.apiFailedAndUserDeciding = false,
    this.source = HistoriqueSource.none,
  });

  HistoriqueState copyWith({
    bool? isLoading,
    HistoriqueCommande? data,
    String? errorMessage,
    bool clearError = false,
    bool? apiFailedAndUserDeciding,
    HistoriqueSource? source,
  }) {
    return HistoriqueState(
      isLoading: isLoading ?? this.isLoading,
      data: data ?? this.data,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      apiFailedAndUserDeciding: apiFailedAndUserDeciding ?? this.apiFailedAndUserDeciding,
      source: source ?? this.source,
    );
  }
}

class HistoriqueNotifier extends StateNotifier<HistoriqueState> {
  final String cmdId;
  final S4TrackDataService _service;

  HistoriqueNotifier(this.cmdId)
      : _service = S4TrackDataService(),
        super(HistoriqueState());

  Future<void> load({bool forceRefresh = false}) async {
    if (state.isLoading) return;

    state = state.copyWith(isLoading: true, clearError: true, apiFailedAndUserDeciding: false);

    try {
      final rawData = await _service.getHistoriqueCommande(cmdId, forceRefresh: forceRefresh);
      
      HistoriqueSource source = HistoriqueSource.api;
      if (_service.fallbackState == FallbackState.accepted) {
        source = HistoriqueSource.local;
      }
      
      final parsed = HistoriqueCommande.fromJson(rawData);
      state = state.copyWith(isLoading: false, data: parsed, source: source);
    } catch (e) {
       if (_service.fallbackState == FallbackState.none) {
           state = state.copyWith(
               isLoading: false,
               errorMessage: e.toString(),
               apiFailedAndUserDeciding: true,
           );
       } else {
           state = state.copyWith(
               isLoading: false,
               errorMessage: e.toString(),
               apiFailedAndUserDeciding: false,
           );
       }
    }
  }

  void declineFallback() {
    _service.setFallbackState(FallbackState.refused);
    state = state.copyWith(apiFailedAndUserDeciding: false);
  }

  void useLocalFallback() {
    _service.setFallbackState(FallbackState.accepted);
    state = state.copyWith(apiFailedAndUserDeciding: false);
    load(forceRefresh: true);
  }

  void refresh() {
    load(forceRefresh: true);
  }
}

final historiqueProvider = StateNotifierProvider.family<HistoriqueNotifier, HistoriqueState, String>((ref, cmdId) {
  return HistoriqueNotifier(cmdId);
});
