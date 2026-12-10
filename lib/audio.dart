import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const local = MethodChannel('mimika/local');

enum SoundCue { whistle, countdown, alarm, tap }

void playSound(SoundCue cue) => unawaited(_playSound(cue));

Future<void> _playSound(SoundCue cue) async {
  try {
    await local.invokeMethod<void>('playSound', cue.name);
  } on PlatformException catch (error) {
    debugPrint('MIMIKA (som): ${error.message}');
  }
}

class ButtonSound extends InheritedWidget {
  const ButtonSound({required this.enabled, required super.child, super.key});

  final bool enabled;

  static void play(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<ButtonSound>()?.enabled ??
        false) {
      playSound(SoundCue.tap);
    }
  }

  @override
  bool updateShouldNotify(ButtonSound oldWidget) =>
      enabled != oldWidget.enabled;
}
