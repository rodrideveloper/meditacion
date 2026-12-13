import 'dart:async';
import 'package:flutter/foundation.dart';
import 'meditation_history_service.dart';
import 'notification_service.dart';

/// Tanto Flutter como Android pueden indicar el fin de la misma práctica.
class SessionCompletion {
  SessionCompletion(this.history, this.notifications);
  final MeditationHistoryService history;
  final NotificationService notifications;
  DateTime? _handled;
  void Function(String)? showAlarm;
  String? _pending;

  void complete(String soundId) {
    final active = history.getActiveSession();
    if (active == null || _handled == active.startedAt) return;
    _handled = active.startedAt;
    unawaited(_record(soundId));
    final show = showAlarm;
    if (show == null) {
      _pending = active.soundId;
    } else {
      show(active.soundId);
    }
  }

  void attach(void Function(String) show) {
    showAlarm = show;
    final sound = _pending;
    _pending = null;
    if (sound != null) show(sound);
  }

  Future<void> _record(String sound) async {
    try {
      await history.completeActiveSession(soundIdFromAlarm: sound);
      await notifications.onSessionCompleted();
    } catch (error) {
      debugPrint('Session completion: $error');
    }
  }
}
