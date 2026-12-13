import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meditation_app/core/services/meditation_history_service.dart';
import 'package:meditation_app/core/services/session_completion.dart';
import 'package:meditation_app/core/services/notification_service.dart';

void main() {
  test(
    'queues cold starts, ignores duplicates and cancelled sessions, accepts the next session',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final history = MeditationHistoryService(prefs);
      final completion = SessionCompletion(
        history,
        NotificationService(prefs, history),
      );
      final shown = <String>[];
      Future<void> start(int day) => history.saveActiveSession(
        duration: const Duration(minutes: 5),
        soundId: 'bosque',
        vibrationEnabled: false,
        startedAt: DateTime(2026, 1, day),
      );
      await start(1);
      completion.complete('bosque');
      completion.complete('bosque');
      completion.attach(shown.add);
      await Future<void>.delayed(Duration.zero);
      expect(shown, ['bosque']);
      expect(history.getHistory(), hasLength(1));
      await start(2);
      await history.clearActiveSession();
      completion.complete('bosque');
      expect(shown, hasLength(1));
      await start(3);
      completion.complete('bosque');
      await Future<void>.delayed(Duration.zero);
      expect(shown, hasLength(2));
      expect(history.getHistory(), hasLength(2));
    },
  );
}
