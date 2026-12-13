import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/native_alarm_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/attention_thread.dart';
import '../../domain/entities/meditation_session.dart';
import '../bloc/meditation_bloc.dart';
import '../../../../core/services/session_completion.dart';
import '../bloc/timer_bloc.dart';
import '../bloc/timer_event.dart';
import '../bloc/timer_state.dart';
import '../widgets/timer_display.dart';

/// Página de meditación activa
class MeditationPage extends StatelessWidget {
  final MeditationSession session;

  const MeditationPage({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TimerBloc>()
        ..add(
          StartTimerEvent(session.duration, deadline: session.expectedEndTime),
        ),
      child: _MeditationPageContent(session: session),
    );
  }
}

class _MeditationPageContent extends StatefulWidget {
  final MeditationSession session;

  const _MeditationPageContent({required this.session});
  @override
  State<_MeditationPageContent> createState() => _SessionState();
}

class _SessionState extends State<_MeditationPageContent>
    with WidgetsBindingObserver {
  bool _busy = false;
  MeditationSession get session => widget.session;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<TimerBloc>().add(const TimerTickEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _showCancelDialog(context);
        }
      },
      child: Scaffold(
        body: Container(
          color: context.palette.background,
          child: SafeArea(
            child: BlocConsumer<TimerBloc, TimerState>(
              listener: (context, state) {
                if (state is TimerCompleted) {
                  getIt<SessionCompletion>().complete(session.sound.id);
                }
              },
              builder: (context, state) {
                final compact = MediaQuery.sizeOf(context).height < 760;
                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        children: [
                          // Header
                          Padding(
                            padding: EdgeInsets.all(compact ? 0 : 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  tooltip: S.of(context).cancelMeditation,
                                  icon: const Icon(Icons.close),
                                  onPressed: () => _showCancelDialog(context),
                                ),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      S.of(context).meditating,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                ),
                                const SizedBox(
                                  width: 48,
                                ), // Placeholder para centrar
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // El hilo da presencia visual sin convertir la sesión en
                          // una señal de progreso o rendimiento.
                          if (!compact)
                            AttentionThread(
                              height: 52,
                              semanticLabel: S.of(context).threadDescription,
                            ),
                          SizedBox(height: compact ? 4 : 24),

                          // Timer circular
                          TimerDisplay(
                            duration: state.duration,
                            remaining: state.remaining,
                            progress: state.progress,
                          ),

                          SizedBox(height: compact ? 4 : 24),

                          // Mensaje motivacional
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              state is TimerPaused
                                  ? S.of(context).motivPaused
                                  : S.of(context).sessionGentlePrompt,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: context.palette.textSecondary,
                                    height: 1.5,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      child: _buildControls(context, state),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControls(BuildContext context, TimerState state) {
    final timerBloc = context.read<TimerBloc>();

    if (state is TimerRunning) {
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: 24,
        runSpacing: 12,
        children: [
          // Botón de pausar
          _ControlButton(
            icon: Icons.pause_rounded,
            label: S.of(context).pause,
            onPressed: () => _pauseSession(context, timerBloc, state),
          ),

          // Botón de cancelar
          _ControlButton(
            icon: Icons.stop_rounded,
            label: S.of(context).stopAction,
            color: context.palette.accent,
            onPressed: () => _showCancelDialog(context),
          ),
        ],
      );
    } else if (state is TimerPaused) {
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: 24,
        runSpacing: 12,
        children: [
          // Botón de reanudar
          _ControlButton(
            icon: Icons.play_arrow_rounded,
            label: S.of(context).resume,
            onPressed: () => _resumeSession(context, timerBloc, state),
          ),

          // Botón de cancelar
          _ControlButton(
            icon: Icons.stop_rounded,
            label: S.of(context).stopAction,
            color: context.palette.accent,
            onPressed: () => _showCancelDialog(context),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _pauseSession(
    BuildContext context,
    TimerBloc timerBloc,
    TimerState state,
  ) async {
    if (_busy) return;
    _busy = true;
    final cancelled = await getIt<NativeAlarmService>().cancelAlarm();
    _busy = false;
    if (!context.mounted) return;
    if (!cancelled) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).cancelFailed)));
      return;
    }
    timerBloc.add(const PauseTimerEvent());
  }

  Future<void> _resumeSession(
    BuildContext context,
    TimerBloc timerBloc,
    TimerState state,
  ) async {
    if (_busy || state is! TimerPaused) return;
    _busy = true;
    final scheduled = await getIt<NativeAlarmService>().scheduleAlarm(
      duration: state.remaining,
      soundId: session.sound.id,
      vibrationEnabled: session.vibrationEnabled,
    );
    _busy = false;
    if (!context.mounted) return;
    if (!scheduled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).alarmRescheduleError)),
      );
      return;
    }
    timerBloc.add(const ResumeTimerEvent());
  }

  void _showCancelDialog(BuildContext context) {
    if (_busy) return;
    final s = S.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.palette.surface,
        title: Text(s.cancelMeditation),
        content: Text(s.cancelMeditationBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.continueAction),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              _busy = true;
              final cancelled = await context
                  .read<MeditationBloc>()
                  .cancelSession();
              _busy = false;
              if (!context.mounted ||
                  ModalRoute.of(context)?.isCurrent != true) {
                return;
              }
              if (!cancelled) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(s.cancelFailed)));
                return;
              }
              context.read<TimerBloc>().add(const StopTimerEvent());
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(
              foregroundColor: context.palette.accent,
            ),
            child: Text(s.cancel),
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final buttonColor = color ?? context.palette.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: label,
          child: Material(
            color: buttonColor.withValues(alpha: 0.2),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                child: Icon(icon, size: 36, color: buttonColor),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
