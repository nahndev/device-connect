part of 'startup_bloc.dart';

sealed class StartupEvent extends Equatable {
  const StartupEvent();

  @override
  List<Object?> get props => [];
}

/// On start and when the window comes back to the front (the user may have changed it in Windows Settings).
final class StartupLoadRequested extends StartupEvent {
  const StartupLoadRequested();
}

final class StartupToggled extends StartupEvent {
  const StartupToggled({required this.isEnabled});

  final bool isEnabled;

  @override
  List<Object?> get props => [isEnabled];
}

final class StartupSettingsRequested extends StartupEvent {
  const StartupSettingsRequested();
}
