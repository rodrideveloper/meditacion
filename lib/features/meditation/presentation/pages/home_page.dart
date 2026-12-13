import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/services/audio_service.dart';
import '../../../../core/services/native_alarm_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/attention_thread.dart';
import '../bloc/meditation_bloc.dart';
import '../bloc/meditation_event.dart';
import '../bloc/meditation_state.dart';
import '../widgets/duration_picker.dart';
import '../widgets/meditation_button.dart';
import 'history_page.dart';
import 'meditation_page.dart';
import 'settings_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<MeditationBloc>()..add(const LoadSettingsEvent()),
    child: const _HomeShell(),
  );
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();
  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: const [_PracticePage(), HistoryPage()],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.circle_outlined),
          selectedIcon: const Icon(Icons.circle),
          label: S.of(context).practiceTab,
        ),
        NavigationDestination(
          icon: const Icon(Icons.timeline_outlined),
          selectedIcon: const Icon(Icons.timeline),
          label: S.of(context).journeyTab,
        ),
      ],
    ),
  );
}

class _PracticePage extends StatefulWidget {
  const _PracticePage();
  @override
  State<_PracticePage> createState() => _PracticeState();
}

class _PracticeState extends State<_PracticePage> {
  bool _starting = false;

  void _settings(MeditationBloc bloc) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const SettingsPage()),
    ),
  );

  Future<void> _start(MeditationBloc bloc) async {
    if (_starting) return;
    _starting = true;
    try {
      if (Platform.isAndroid) {
        final alarm = getIt<NativeAlarmService>();
        final notification = await Permission.notification.status;
        final exact = await alarm.canScheduleExactAlarms();
        final full = await alarm.canUseFullScreen();
        if (!mounted) return;
        if (!notification.isGranted || !exact || !full) {
          final s = S.of(context);
          final proceed = await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              content: Text(s.alarmPermission),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(s.continueAction),
                ),
              ],
            ),
          );
          if (proceed != true || !mounted) return;
          if (!notification.isGranted) {
            final result = await Permission.notification.request();
            if (!result.isGranted) {
              if (result.isPermanentlyDenied) await openAppSettings();
              return;
            }
          }
          if (!exact) {
            await Permission.scheduleExactAlarm.request();
            return;
          }
          if (!full) {
            await alarm.openFullScreenSettings();
            return;
          }
        }
      }
      if (!mounted) return;
      final state = bloc.state;
      if (state is! MeditationReady) return;
      final high = await isAlarmVolumeHigh(state.alarmVolume);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (high) {
        final s = S.of(context);
        final proceed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            content: Text(s.highAlarmVolume),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(s.continueAction),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(s.adjustVolume),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (proceed == false) _settings(bloc);
        if (proceed != true) return;
      }
      bloc.add(const StartMeditationEvent());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(S.of(context).alarmPermission)));
      }
    } finally {
      _starting = false;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    color: context.palette.background,
    child: SafeArea(
      child: BlocConsumer<MeditationBloc, MeditationState>(
        listener: (context, state) {
          if (state is MeditationInProgress) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<MeditationBloc>(),
                  child: MeditationPage(session: state.session),
                ),
              ),
            );
          } else if (state is MeditationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: context.palette.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is MeditationLoading) {
            return Center(
              child: CircularProgressIndicator(color: context.palette.primary),
            );
          }
          if (state is! MeditationReady) return const SizedBox.shrink();
          final bloc = context.read<MeditationBloc>();
          final enlarged = MediaQuery.textScalerOf(context).scale(16) > 23;
          final compact = MediaQuery.sizeOf(context).height < 760;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            compact ? 2 : 12,
                            20,
                            20,
                          ),
                          sliver: SliverList.list(
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'volver',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontFamily: 'Newsreader',
                                          fontSize: 29,
                                          letterSpacing: -1,
                                        ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: S.of(context).settingsTitle,
                                    icon: Icon(
                                      Icons.tune,
                                      color: context.palette.textSecondary,
                                    ),
                                    onPressed: () => _settings(bloc),
                                  ),
                                ],
                              ),
                              SizedBox(height: compact ? 4 : 22),
                              if (!enlarged)
                                Text(
                                  S.of(context).homeGreeting,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontFamily: 'Newsreader',
                                        fontSize: 32,
                                        fontWeight: FontWeight.w400,
                                      ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                S.of(context).homeSubtitle,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              SizedBox(height: compact ? 4 : 24),
                              if (!enlarged)
                                AttentionThread(
                                  height: compact ? 28 : 72,
                                  semanticLabel: S
                                      .of(context)
                                      .threadDescription,
                                ),
                              SizedBox(height: compact ? 4 : 18),
                              DurationPicker(
                                selectedMinutes: state.durationMinutes,
                                onChanged: (minutes) =>
                                    bloc.add(ChangeDurationEvent(minutes)),
                              ),
                              const SizedBox(height: 4),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => _settings(bloc),
                                  icon: const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    '${S.of(context).soundSummary} · ${S.of(context).soundName(state.selectedSound.id)}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                S.of(context).gentleReturn,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: MeditationButton(
                      isActive: false,
                      onPressed: () => _start(bloc),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
