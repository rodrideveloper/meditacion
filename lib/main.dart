import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'app.dart';
import 'core/di/injection_container.dart';
import 'core/services/native_alarm_service.dart';
import 'core/services/audio_service.dart';
import 'core/services/session_completion.dart';
import 'core/services/notification_service.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Configurar orientación solo vertical
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configurar estilo de la barra de estado
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Inicializar dependencias
  await initializeDependencies();

  // Inicializar servicios
  final nativeAlarmService = getIt<NativeAlarmService>();
  await nativeAlarmService.initialize();

  final audioService = getIt<AudioService>();
  await audioService.initialize();

  final notificationService = getIt<NotificationService>();
  await notificationService.initialize();

  final completion = getIt<SessionCompletion>();
  nativeAlarmService.onAlarmTriggered = completion.complete;
  final pending = await nativeAlarmService.checkPendingAlarm();
  if (pending != null) completion.complete(pending);

  FlutterNativeSplash.remove();
  runApp(const MeditationApp());
}
