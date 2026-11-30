import 'package:material_ui/material_ui.dart';

/// Aushang-Schild im Alurahmen mit Nieten, wie das Farm-Schild links oben.
class AluSign extends StatelessWidget {
  const AluSign({
    super.key,
    required this.width,
    this.height = 104,
    required this.header,
    required this.label,
    required this.action,
    required this.icon,
    required this.semanticsLabel,
    required this.onPressed,
    this.highlight = false,
    this.compact = false,
  });

  final double width;
  final double height;
  final String header;
  final String label;
  final String action;
  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onPressed;

  /// Neu freigeschaltet: goldener Schein.
  final bool highlight;

  /// Kleines Schild fürs Handy: niedriger, kleinere Schrift, ohne Kopfzeile.
  final bool compact;

  static const _rivet = ExcludeSemantics(
    child: Icon(Icons.circle, size: 5, color: Color(0xFF9BA5A1)),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFF42494A), width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF3F3E6),
            Color(0xFF929B9B),
            Color(0xFFD9DDCF),
            Color(0xFF677475),
          ],
        ),
        boxShadow: [
          const BoxShadow(color: Color(0xAA1B1512), offset: Offset(3, 5)),
          if (highlight)
            const BoxShadow(
              color: Color(0xCCFFD34D),
              blurRadius: 18,
              spreadRadius: 3,
            ),
        ],
      ),
      padding: EdgeInsets.all(compact ? 3 : 5),
      child: Stack(
        children: [
          FilledButton(
            style: FilledButton.styleFrom(
              fixedSize: Size(width, compact ? 58 : 104),
              backgroundColor: highlight
                  ? const Color(0xFF5D4523)
                  : const Color(0xFF2B3340),
              foregroundColor: const Color(0xFFFFF3D0),
              side: BorderSide(
                color: highlight
                    ? const Color(0xFFFFD34D)
                    : const Color(0xFF9FB0BE),
                width: 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 14),
            ),
            onPressed: onPressed,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!compact)
                  ExcludeSemantics(
                    child: Text(
                      header,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        color: Color(0xFFF0BE78),
                      ),
                    ),
                  ),
                if (!compact) const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: compact ? 20 : 34),
                    SizedBox(width: compact ? 5 : 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 14 : 20,
                          fontWeight: FontWeight.w900,
                        ),
                        semanticsLabel: semanticsLabel,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 2 : 4),
                ExcludeSemantics(
                  child: Text(
                    action,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: compact ? 9 : 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: compact ? 1 : 1.5,
                      color: Color(0xFFFFD34D),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            const Positioned(top: 5, left: 5, child: _rivet),
            const Positioned(top: 5, right: 5, child: _rivet),
          ],
        ],
      ),
    );
  }
}
