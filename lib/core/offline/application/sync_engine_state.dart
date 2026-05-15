/// Senkron motoru durumu (UI yok; debug / ileride gösterge için).
final class SyncEngineState {
  const SyncEngineState({
    required this.isFlushing,
    required this.pendingOpLogCount,
    this.lastError,
  });

  final bool isFlushing;
  final int pendingOpLogCount;
  final String? lastError;

  static const idle = SyncEngineState(isFlushing: false, pendingOpLogCount: 0);

  SyncEngineState copyWith({
    bool? isFlushing,
    int? pendingOpLogCount,
    String? lastError,
    bool clearLastError = false,
  }) {
    return SyncEngineState(
      isFlushing: isFlushing ?? this.isFlushing,
      pendingOpLogCount: pendingOpLogCount ?? this.pendingOpLogCount,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}
