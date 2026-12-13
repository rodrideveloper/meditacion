import 'package:equatable/equatable.dart';

/// Eventos del BLoC del timer
abstract class TimerEvent extends Equatable {
  const TimerEvent();

  @override
  List<Object?> get props => [];
}

/// Iniciar el timer
class StartTimerEvent extends TimerEvent {
  final Duration duration;

  final DateTime? deadline;
  const StartTimerEvent(this.duration, {this.deadline});

  @override
  List<Object> get props => [duration];
}

/// Tick del timer (cada segundo)
class TimerTickEvent extends TimerEvent {
  const TimerTickEvent();
}

/// Pausar el timer
class PauseTimerEvent extends TimerEvent {
  const PauseTimerEvent();
}

/// Reanudar el timer
class ResumeTimerEvent extends TimerEvent {
  const ResumeTimerEvent();
}

/// Detener el timer
class StopTimerEvent extends TimerEvent {
  const StopTimerEvent();
}
