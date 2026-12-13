import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../constants/sound_constants.dart';

/// Compara los dos controles, sin estimar decibeles ni modificar el sistema.
Future<bool> isAlarmVolumeHigh(double appVolume) async {
  const threshold = 0.8;
  if (defaultTargetPlatform != TargetPlatform.android ||
      appVolume < threshold) {
    return false;
  }
  try {
    final manager = AndroidAudioManager();
    const alarm = AndroidStreamType.alarm;
    final levels = await Future.wait([
      manager.getStreamVolume(alarm),
      manager.getStreamMaxVolume(alarm),
    ]).timeout(const Duration(milliseconds: 500));
    final [current, maximum] = levels;
    return maximum > 0 && current >= maximum * threshold;
  } catch (error) {
    // La consulta es opcional y nunca debe impedir iniciar la práctica.
    debugPrint('Alarm volume unavailable: $error');
    return false;
  }
}

/// Servicio para manejar la reproducción de audio
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  AudioPlayer? _player;

  int _generation = 0;
  bool _isPlaying = false;
  String? _currentPreviewId;

  /// Estado de reproducción
  bool get isPlaying => _isPlaying;

  /// ID del sonido en preview actualmente (null si no hay)
  String? get currentPreviewId => _currentPreviewId;

  /// Inicializar el servicio de audio
  Future<void> initialize() async {
    // Configurar audio session para usar el canal de alarma
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions:
            AVAudioSessionCategoryOptions.mixWithOthers,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy:
            AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.alarm, // Usar canal de ALARMA
          flags: AndroidAudioFlags.audibilityEnforced,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: false,
      ),
    );

    debugPrint('AudioService initialized with ALARM stream');
  }

  /// Crea un AudioPlayer limpio, liberando el anterior si existe
  AudioPlayer _freshPlayer() {
    _player?.dispose();
    _isPlaying = false;
    _currentPreviewId = null;
    return _player = AudioPlayer();
  }

  Future<void> playPreview(
    MeditationSound sound, {
    required double volume,
  }) async {
    final generation = ++_generation;
    final player = _freshPlayer();
    _currentPreviewId = sound.id;
    try {
      await player.setAsset(sound.assetPath);
      if (generation != _generation) return;
      await player.setVolume(volume.clamp(0.0, 1.0));
      if (generation != _generation) return;
      _isPlaying = true;
      await player.play();
    } catch (error) {
      debugPrint('Preview failed: $error');
    } finally {
      if (generation == _generation) await stop();
    }
  }

  /// Reproducir alarma en bucle al volumen configurado
  Future<void> playAlarm(
    MeditationSound sound, {
    double maxVolume = 1.0,
  }) async {
    try {
      final generation = ++_generation;
      final player = _freshPlayer();

      final targetVolume = maxVolume.clamp(0.0, 1.0);
      debugPrint('Alarm: loading asset ${sound.assetPath}');
      final duration = await player.setAsset(sound.assetPath);
      debugPrint('Alarm: asset loaded, duration=$duration');
      await player.setLoopMode(LoopMode.one);
      debugPrint('Alarm: loop mode set');

      // Arrancar directamente al volumen objetivo (sin fade-in problemático)
      await player.setVolume(targetVolume);
      debugPrint('Alarm: volume set to $targetVolume');
      if (generation != _generation) return;
      player
          .play(); // No await — play() es un Future que se completa cuando termina
      _isPlaying = true;
      debugPrint('Alarm sound started at volume $targetVolume');
    } catch (e) {
      debugPrint('Error playing alarm: $e');
      _isPlaying = false;
    }
  }

  /// Detener reproducción
  Future<void> stop() async {
    ++_generation;
    final player = _player;
    _player = null;
    _isPlaying = false;
    _currentPreviewId = null;
    try {
      await player?.dispose();
    } catch (error) {
      debugPrint('Audio stop failed: $error');
    }
  }

  Future<void> setVolume(double volume) async {
    await _player?.setVolume(volume.clamp(0.0, 1.0));
  }

  Future<void> dispose() => stop();
}
