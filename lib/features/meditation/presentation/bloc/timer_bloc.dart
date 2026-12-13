import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'timer_event.dart';
import 'timer_state.dart';

class TimerBloc extends Bloc<TimerEvent, TimerState> {
  final DateTime Function() _now;
  Timer? _timer;
  late DateTime _deadline;

  TimerBloc({DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const TimerInitial()) {
    on<StartTimerEvent>((event, emit) {
      _deadline = event.deadline ?? _now().add(event.duration);
      _refresh(emit, event.duration);
    });
    on<TimerTickEvent>((_, emit) {
      if (state is TimerRunning) _refresh(emit, state.duration);
    });
    on<PauseTimerEvent>((_, emit) {
      if (state is! TimerRunning) return;
      _timer?.cancel();
      final remaining = _deadline.difference(_now());
      if (remaining <= Duration.zero) {
        emit(TimerCompleted(duration: state.duration));
      } else {
        emit(TimerPaused(duration: state.duration, remaining: remaining));
      }
    });
    on<ResumeTimerEvent>((_, emit) {
      if (state is! TimerPaused) return;
      _deadline = _now().add(state.remaining);
      _refresh(emit, state.duration);
    });
    on<StopTimerEvent>((_, emit) {
      _timer?.cancel();
      emit(const TimerStopped());
    });
  }

  // El callback sólo despierta la UI. El reloj sigue avanzando si Android la suspende.
  void _refresh(Emitter<TimerState> emit, Duration duration) {
    _timer?.cancel();
    final left = _deadline.difference(_now());
    if (left <= Duration.zero) {
      emit(TimerCompleted(duration: duration));
      return;
    }
    final remaining = left > duration ? duration : left;
    emit(TimerRunning(duration: duration, remaining: remaining));
    final micros =
        (remaining.inMicroseconds - 1) % Duration.microsecondsPerSecond + 1;
    _timer = Timer(
      Duration(microseconds: micros),
      () => add(const TimerTickEvent()),
    );
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
