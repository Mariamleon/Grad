import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays short sound-effect audio clips from the assets/sounds/ directory.
///
/// Supported events:
/// - **fileUploadSuccess** — played after a file uploads successfully.
/// - **fileUploadError**   — played when a file upload fails.
/// - **fileProcess**       — played when file processing starts.
///
/// Usage:
/// ```dart
/// final sfx = SoundEffectService.instance;
/// await sfx.playUploadSuccess();
/// ```
class SoundEffectService {
  SoundEffectService._();

  static final SoundEffectService instance = SoundEffectService._();

  final AudioPlayer _player = AudioPlayer();

  // ---------------------------------------------------------------------------
  // Asset paths — UPDATE THESE with your actual file names inside assets/sounds/
  // ---------------------------------------------------------------------------

  /// TODO: Replace with your actual asset file name, e.g. 'sounds/upload_success.mp3'
  static const String _uploadSuccessPath = 'sounds/file_upload_success.mp3';

  /// TODO: Replace with your actual asset file name, e.g. 'sounds/upload_error.mp3'
  static const String _uploadErrorPath = 'sounds/file_upload_error.mp3';

  /// TODO: Replace with your actual asset file name, e.g. 'sounds/file_process.mp3'
  static const String _fileProcessPath = 'sounds/file_process.mp3';

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Play the "upload success" sound effect.
  Future<void> playUploadSuccess() => _play(_uploadSuccessPath);

  /// Play the "upload error" sound effect.
  Future<void> playUploadError() => _play(_uploadErrorPath);

  /// Play the "file processing" sound effect.
  Future<void> playFileProcess() => _play(_fileProcessPath);

  /// Stop any currently playing sound effect.
  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('SFX STOP ERROR -> $e');
    }
  }

  /// Release resources. Call this when the app is shutting down.
  void dispose() {
    _player.dispose();
  }

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  Future<void> _play(String assetPath) async {
    try {
      debugPrint('SFX -> playing $assetPath');
      await _player.stop();
      await _player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('SFX PLAY ERROR -> $e');
    }
  }
}
