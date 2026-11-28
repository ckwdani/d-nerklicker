import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class KnifeCursor extends StatelessWidget {
  const KnifeCursor({super.key, required this.position});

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
              // Align the diagonal sprite's blade tip with the pointer.
              left: (tip?.dx ?? 0) - 5,
              top: (tip?.dy ?? 0) - 12,
              child: Offstage(offstage: tip == null, child: child),
            ),
          ],
        ),
        child: Image.asset(
          'example art/knife.png',
          width: 180,
          height: 120,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
