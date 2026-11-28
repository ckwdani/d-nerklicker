import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:audioplayers_web/audioplayers_web.dart';

/// Let subtle cutting and vocal rate variations change pitch naturally.
void disablePitchCorrection(String playerId) {
  final platform = AudioplayersPlatformInterface.instance;
  if (platform is WebAudioplayersPlatform) {
    platform.getPlayer(playerId).player?.preservesPitch = false;
  }
}
