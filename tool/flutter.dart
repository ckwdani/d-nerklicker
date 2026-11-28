import 'dart:io';

import 'generate_audio.dart' as audio;

/// Build entry point: source-controlled synthesis, never generated WAVs.
Future<void> main(List<String> arguments) async {
  if (arguments.isEmpty ||
      !const ['build', 'run', 'test'].contains(arguments.first)) {
    stderr.writeln('Usage: dart run tool/flutter.dart <build|run|test> [args]');
    exitCode = 64;
    return;
  }

  Directory.current = Directory.fromUri(Platform.script.resolve('../'));
  audio.main();
  final flutter = await Process.start(
    Platform.isWindows ? 'flutter.bat' : 'flutter',
    arguments,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  exitCode = await flutter.exitCode;
}
