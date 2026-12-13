/// The taken slots of the chosen branch and date.
sealed class SlotsState {
  const SlotsState();
}

/// No branch and date chosen yet.
final class SlotsIdle extends SlotsState {
  const SlotsIdle();
}

final class SlotsLoading extends SlotsState {
  const SlotsLoading();
}

final class SlotsLoaded extends SlotsState {
  const SlotsLoaded(this.taken);

  final Set<String> taken;
}

final class SlotsFailure extends SlotsState {
  const SlotsFailure(this.message);

  final String message;
}
