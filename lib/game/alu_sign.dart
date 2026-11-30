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
      padding: const EdgeInsets.all(5),
      child: Stack(
        children: [
          FilledButton(
            style: FilledButton.styleFrom(
              fixedSize: Size(width, height),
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
              padding: EdgeInsets.symmetric(horizontal: height < 104 ? 6 : 14),
            ),
            onPressed: onPressed,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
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
                SizedBox(height: height < 104 ? 1 : 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: height < 104 ? 24 : 34),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: height < 104 ? 16 : 20,
                          fontWeight: FontWeight.w900,
                        ),
                        semanticsLabel: semanticsLabel,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height < 104 ? 1 : 4),
                ExcludeSemantics(
                  child: Text(
                    action,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: Color(0xFFFFD34D),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(top: 5, left: 5, child: _rivet),
          const Positioned(top: 5, right: 5, child: _rivet),
        ],
      ),
    );
  }
}
