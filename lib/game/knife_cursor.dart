import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Original manual knife overlay shared by mouse, touch and stylus input.
class KnifeCursor extends StatelessWidget {
  const KnifeCursor({super.key, required this.position});

  static const asset = 'example art/knife.png';
  static const spriteSize = Size(180, 120);
  // Blade-edge contact on the original 1536x1024 illustration.
  static const hotspot = Offset(6.56, 18.05);

  final ValueListenable<Offset?> position;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<Offset?>(
        valueListenable: position,
        builder: (context, tip, child) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              // The blade's exposed cutting edge, not the grip, is the pointer.
              left: (tip?.dx ?? 0) - hotspot.dx,
              top: (tip?.dy ?? 0) - hotspot.dy,
              child: Offstage(offstage: tip == null, child: child),
            ),
          ],
        ),
        child: Image.asset(
          asset,
          width: spriteSize.width,
          height: spriteSize.height,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
