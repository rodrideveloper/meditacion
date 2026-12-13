import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meditation_app/app.dart';
import 'package:meditation_app/core/di/injection_container.dart';
import 'package:meditation_app/core/services/audio_service.dart';
import 'package:meditation_app/core/services/session_completion.dart';
import 'package:meditation_app/core/services/meditation_history_service.dart';
import 'package:meditation_app/core/constants/sound_constants.dart';
import 'package:meditation_app/features/meditation/presentation/bloc/timer_bloc.dart';
import 'package:meditation_app/features/meditation/presentation/widgets/meditation_button.dart';
import 'package:meditation_app/features/meditation/presentation/pages/alarm_fullscreen_page.dart';

class _Audio extends Mock implements AudioService {}

void main() {
  for (final mode in [
    'light',
    'dark',
    'small',
    'large',
    'english',
    'en-light',
    'en-dark',
  ]) {
    testWidgets('practice and silence once · $mode', (t) async {
      final small = !mode.endsWith('light') && !mode.endsWith('dark');
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = small ? const Size(320, 640) : const Size(390, 780);
      if (mode == 'large' || mode == 'english') {
        t.platformDispatcher.textScaleFactorTestValue = 2;
      }
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await t.runAsync(() async {
        for (final name in ['Newsreader', 'SourceSans3', 'MaterialIcons']) {
          final loader = FontLoader(name);
          for (final w
              in name == 'MaterialIcons'
                  ? ['Regular']
                  : ['Regular', 'Medium']) {
            loader.addFont(
              rootBundle.load(
                name == 'MaterialIcons'
                    ? 'fonts/MaterialIcons-Regular.otf'
                    : 'assets/fonts/$name-$w.ttf',
              ),
            );
          }
          await loader.load();
        }
      });
      SharedPreferences.setMockInitialValues({
        'app_locale': mode.startsWith('en') ? 'en' : 'es',
        'appearance_mode': mode.endsWith('dark') ? 'dark' : 'light',
      });
      await initializeDependencies();
      addTearDown(getIt.reset);
      await getIt.unregister<AudioService>();
      final audio = _Audio();
      when(() => audio.stop()).thenAnswer((_) async {});
      registerFallbackValue(MeditationSound.defaultSound);
      when(
        () => audio.playAlarm(any(), maxVolume: any(named: 'maxVolume')),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<AudioService>(audio);
      await getIt.unregister<TimerBloc>();
      final start = DateTime.now();
      final clock = t.binding.clock;
      final initial = clock.now();
      getIt.registerFactory(
        () => TimerBloc(now: () => start.add(clock.now().difference(initial))),
      );
      const channel = MethodChannel(
        'com.rodrigorodriguez.meditationtimer/alarm',
      );
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => true,
      );
      final key = GlobalKey();
      Future<void> screen(String page) async {
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: page);
        const output = String.fromEnvironment('CAPTURE_DIR');
        if (output.isEmpty) return;
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$output/$mode-$page.png',
          ).writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      await t.pumpWidget(
        RepaintBoundary(key: key, child: const MeditationApp()),
      );
      await screen('home');
      await t.tap(find.byIcon(Icons.timeline_outlined));
      await screen('history');
      await t.tap(find.byIcon(Icons.circle_outlined));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.tune));
      await screen('settings');
      await t.drag(find.byType(ListView).first, const Offset(0, -950));
      await screen('preferences');
      await t.pageBack();
      await t.pumpAndSettle();
      final begin = find.byType(MeditationButton);
      expect(begin.hitTestable(), findsOneWidget);
      await t.tap(begin);
      await screen('session');
      await t.ensureVisible(find.byIcon(Icons.pause_rounded));
      await t.tap(find.byIcon(Icons.pause_rounded));
      await screen('paused');
      await t.ensureVisible(find.byIcon(Icons.play_arrow_rounded));
      await t.tap(find.byIcon(Icons.play_arrow_rounded));
      await t.pumpAndSettle();
      await t.pump(const Duration(minutes: 11));
      await screen('alarm');
      expect(find.byType(AlarmFullScreenPage), findsOneWidget);
      getIt<SessionCompletion>().complete('angelical');
      await t.pumpAndSettle();
      verify(() => audio.playAlarm(any(), maxVolume: 0.8)).called(1);
      expect(getIt<MeditationHistoryService>().getHistory(), hasLength(1));
      await t.tap(find.byIcon(Icons.stop_rounded));
      await screen('return');
      expect(begin.hitTestable(), findsOneWidget);
      await t.tap(find.byIcon(Icons.timeline_outlined));
      await screen('journey');
      await t.pumpWidget(const SizedBox());
    });
  }
}
