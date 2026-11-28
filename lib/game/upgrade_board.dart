import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/upgrade_panel.dart';

/// Upgrade-Aushang: Aluminiumrahmen mit Menütafel wie über der Theke einer
/// Fastfood-Bude. Nur Darstellung; was gekauft wird, entscheidet der
/// [GameScreen]. Alle Bausteine kommen ohne Bild-Assets aus.
abstract final class BoardColors {
  static const board = Color(0xFF151210);
  static const boardGlow = Color(0xFF2A2523);
  static const name = Color(0xFFF3E6D6);
  static const description = Color(0xFFCDBFAF);
  static const effect = Color(0xFFB8F08F);
  static const accent = Color(0xFFF0A23A);
  static const accentDark = Color(0xFFB5701F);
  static const hint = Color(0xFFFFD38A);
  static const gold = Color(0xFFFFD34D);
  static const goldGlow = Color(0xFFFFC83A);
  static const divider = Color(0xFF4A3E36);
  static const muted = Color(0xFFA8998A);
  static const ink = Color(0xFF1B1512);
  static const bought = Color(0xFF4F8F3A);
  static const boughtText = Color(0xFF7BD35A);
  static const signRed = Color(0xFF8D2A22);

  /// Vertikaler Verlauf des gebürsteten Aluminiumprofils.
  static const aluStops = [
    Color(0xFFEEF1F3),
    Color(0xFFB9BFC4),
    Color(0xFFDFE3E6),
    Color(0xFF9AA1A7),
    Color(0xFFCFD4D8),
    Color(0xFF8C9399),
  ];
}

/// Farbe einer Rubrik-Kopfleiste.
enum BoardCategoryTone {
  red(Color(0xFFC2382B), Color(0xFF8D2A22)),
  green(Color(0xFF4F8F3A), Color(0xFF2F6224)),
  locked(Color(0xFF4A4440), Color(0xFF2E2926));

  const BoardCategoryTone(this.top, this.bottom);
  final Color top;
  final Color bottom;
}

/// Gebürsteter Aluminiumrahmen mit vier Schrauben um die Tafel.
class AluFrame extends StatelessWidget {
  const AluFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: BoardColors.aluStops,
          stops: [0, .18, .42, .60, .82, 1],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA000000),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: CustomPaint(
        painter: const _BrushedAluPainter(),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(11),
              child: DecoratedBox(
                // Falz: dunkle Linie innen, helle Kante außen.
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFF6F767C)),
                  boxShadow: const [
                    BoxShadow(color: Color(0xAAF4F6F7), spreadRadius: 1),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: child,
                ),
              ),
            ),
            for (final a in const [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Align(
                alignment: a,
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: _Screw(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Haarlinien und Kantenlicht auf dem Alu-Profil.
class _BrushedAluPainter extends CustomPainter {
  const _BrushedAluPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = const Color(0x2EFFFFFF);
    final dark = Paint()..color = const Color(0x14000000);
    for (var x = 1.0; x < size.width; x += 3) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), light);
      canvas.drawRect(Rect.fromLTWH(x + 1, 0, 1, size.height), dark);
    }
    final r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x88FFFFFF), Color(0x00FFFFFF), Color(0xFF5D646A)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BrushedAluPainter oldDelegate) => false;
}

class _Screw extends StatelessWidget {
  const _Screw();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFFFFFFF), Color(0xFFC9CED2), Color(0xFF7D848A)],
          stops: [0, .35, .8],
        ),
        boxShadow: [BoxShadow(color: Color(0x88000000), blurRadius: 1)],
      ),
      child: Transform.rotate(
        angle: -35 * math.pi / 180,
        child: const Center(
          child: SizedBox(
            width: 6,
            height: 1,
            child: ColoredBox(color: Color(0xFF555C62)),
          ),
        ),
      ),
    );
  }
}

/// Dunkle Menütafel mit leuchtendem Kopf; [body] scrollt darunter.
class MenuBoard extends StatelessWidget {
  const MenuBoard({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.4,
          colors: [BoardColors.boardGlow, BoardColors.board],
        ),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LightboxHeader(title: title),
              Expanded(child: body),
            ],
          ),
          // Schatten unter dem Leuchtkopf und am unteren Rand.
          const Positioned(
            top: 44,
            left: 0,
            right: 0,
            height: 14,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [BoardColors.board, Color(0x00151210)],
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 20,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00151210), BoardColors.board],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _GlarePainter())),
          ),
        ],
      ),
    );
  }
}

class _LightboxHeader extends StatelessWidget {
  const _LightboxHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD36A), BoardColors.accent, Color(0xFFD9822A)],
          stops: [0, .55, 1],
        ),
        border: Border(
          top: BorderSide(color: Color(0xFFFFF3C4), width: 2),
          bottom: BorderSide(color: Color(0xFF9B5A1A), width: 2),
        ),
        boxShadow: [BoxShadow(color: Color(0x88F0A23A), blurRadius: 18)],
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '★',
              style: TextStyle(fontSize: 12, color: BoardColors.signRed),
            ),
            const SizedBox(width: 8),
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: Color(0xFF2A160A),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              '★',
              style: TextStyle(fontSize: 12, color: BoardColors.signRed),
            ),
          ],
        ),
      ),
    );
  }
}

/// Schräger Glanzstreifen über der Tafel.
class _GlarePainter extends CustomPainter {
  const _GlarePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .22;
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(0, w * 2.2)
        ..close(),
      Paint()..color = const Color(0x10FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_GlarePainter oldDelegate) => false;
}

/// Rubrik-Kopfleiste wie eine Menükategorie: links Titel, rechts Zusatz.
class BoardCategory extends StatelessWidget {
  const BoardCategory({
    super.key,
    required this.title,
    this.note,
    this.tone = BoardCategoryTone.red,
  });

  final String title;
  final String? note;
  final BoardCategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final locked = tone == BoardCategoryTone.locked;
    final color = locked ? BoardColors.muted : const Color(0xFFFFFFFF);
    return Container(
      height: 22,
      margin: const EdgeInsets.fromLTRB(8, 10, 8, 4),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tone.top, tone.bottom],
        ),
        border: const Border(top: BorderSide(color: Color(0x22FFFFFF))),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
                color: color,
              ),
            ),
          ),
          if (note != null)
            Text(
              note!.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: .6,
                color: color.withValues(alpha: .85),
              ),
            ),
        ],
      ),
    );
  }
}

/// Gesperrte Rubrik: ausgegraute Platzhalterzeile mit schrägem
/// „Demnächst“-Schild und der Bedingung darauf.
class LockedCategory extends StatelessWidget {
  const LockedCategory({super.key, required this.condition});

  final String condition;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: .35,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  const _RowNumber(label: '?', muted: true),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: BoardColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const PriceTag(price: '??? €', caption: '', enabled: false),
                ],
              ),
            ),
          ),
          Transform.rotate(
            angle: -6 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 5),
              decoration: BoxDecoration(
                color: BoardColors.name,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: BoardColors.signRed, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    UpgradePanelStrings.comingSoon,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: BoardColors.signRed,
                    ),
                  ),
                  Text(
                    condition,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5A3A20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gestrichelte Trennlinie zwischen zwei Menüzeilen.
class BoardDivider extends StatelessWidget {
  const BoardDivider({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8 + indent, 0, 8, 0),
      child: const SizedBox(
        height: 1,
        width: double.infinity,
        child: CustomPaint(painter: _DashPainter()),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = BoardColors.divider;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 3, 1), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}

class _RowNumber extends StatelessWidget {
  const _RowNumber({
    required this.label,
    this.sub = false,
    this.golden = false,
    this.muted = false,
  });

  final String label;
  final bool sub;
  final bool golden;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final size = sub ? 16.0 : 22.0;
    final color = muted
        ? BoardColors.divider
        : sub
        ? const Color(0xFF5A4C42)
        : golden
        ? BoardColors.gold
        : BoardColors.accent;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: sub
            ? null
            : const Border(
                bottom: BorderSide(color: BoardColors.accentDark, width: 2),
              ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: sub ? 9 : 11,
          fontWeight: FontWeight.w900,
          color: sub ? BoardColors.name : BoardColors.ink,
        ),
      ),
    );
  }
}

/// Eine Zeile auf dem Aushang. Antippen der Zeile klappt die Beschreibung
/// auf, der Preis-Knopf rechts kauft.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.number,
    required this.name,
    required this.level,
    required this.maxLevel,
    required this.effect,
    required this.description,
    required this.button,
    this.icon,
    this.levelName,
    this.levelNameKey,
    this.hint,
    this.hintKey,
    this.golden = false,
    this.sub = false,
    this.expanded = false,
    this.onToggle,
  });

  final String number;
  final String name;
  final int level;
  final int? maxLevel;
  final String effect;
  final String description;
  final Widget button;
  final IconData? icon;
  final String? levelName;
  final Key? levelNameKey;
  final String? hint;
  final Key? hintKey;
  final bool golden;
  final bool sub;
  final bool expanded;
  final VoidCallback? onToggle;

  /// Bis zu so vielen Stufen zeigt die Zeile Kästchen statt nur der Zahl.
  static const maxPips = 12;

  @override
  Widget build(BuildContext context) {
    final max = maxLevel;
    final pips = max != null && max > 1 && max <= maxPips;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: sub ? 12 : 14, color: BoardColors.accent),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: sub ? 12 : 13.5,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: BoardColors.name,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          runSpacing: 1,
          children: [
            // Bei schmaler Zeile (großes Preisschild) schrumpfen die Kästchen.
            if (pips)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _Pips(level: level, max: max),
              ),
            if (max != 1)
              Text(
                max != null
                    ? UpgradePanelStrings.levelOf(level, max)
                    : UpgradePanelStrings.level(level),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: BoardColors.accent,
                ),
              ),
            if (levelName != null)
              Text(
                levelName!,
                key: levelNameKey,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: BoardColors.hint,
                ),
              ),
          ],
        ),
        if (expanded) ...[
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(4),
            color: const Color(0x08FFFFFF),
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 11,
                height: 1.3,
                color: BoardColors.description,
              ),
            ),
          ),
        ],
        const SizedBox(height: 2),
        Text(
          effect,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: BoardColors.effect,
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            key: hintKey,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: golden ? BoardColors.gold : BoardColors.hint,
            ),
          ),
      ],
    );
    return Container(
      margin: EdgeInsets.fromLTRB(sub ? 37 : 4, 2, 4, 2),
      decoration: golden
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: BoardColors.gold, width: 1.5),
              gradient: const LinearGradient(
                colors: [Color(0xFF3A2C12), Color(0xFF2A211C)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x55FFC83A), blurRadius: 12),
              ],
            )
          : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(5),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 7, 4, 7),
            child: Row(
              children: [
                _RowNumber(label: number, sub: sub, golden: golden),
                const SizedBox(width: 7),
                Expanded(child: info),
                const SizedBox(width: 6),
                button,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.level, required this.max});

  final int level;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Container(
            width: 4,
            height: 6,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: i < level ? BoardColors.accent : const Color(0xFF3A302A),
              border: i < level
                  ? null
                  : Border.all(color: const Color(0xFF5A4C42), width: .5),
            ),
          ),
      ],
    );
  }
}

/// Erhabenes Preisschild als Kauf-Knopf. Drückt sich beim Antippen ein.
class PriceTag extends StatefulWidget {
  const PriceTag({
    super.key,
    required this.price,
    required this.caption,
    required this.enabled,
    this.golden = false,
    this.small = false,
    this.onPressed,
  });

  final String price;
  final String caption;
  final bool enabled;
  final bool golden;
  final bool small;
  final VoidCallback? onPressed;

  @override
  State<PriceTag> createState() => _PriceTagState();
}

class _PriceTagState extends State<PriceTag> {
  bool _down = false;

  void _setDown(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.enabled && widget.onPressed != null;
    final pressed = on && _down;
    final colors = !on
        ? const [Color(0xFF4A403A), Color(0xFF3A302A), Color(0xFF3A302A)]
        : widget.golden
        ? const [Color(0xFFFFF2A8), BoardColors.gold, Color(0xFFE0A92A)]
        : const [Color(0xFFFFC35E), BoardColors.accent, Color(0xFFE08D2A)];
    final edge = !on
        ? const Color(0xFF221B17)
        : widget.golden
        ? const Color(0xFF8F6A10)
        : const Color(0xFF9B5A1A);
    final text = on ? BoardColors.ink : const Color(0xFF8A7B6E);
    final h = widget.small ? 32.0 : 38.0;
    return Semantics(
      button: true,
      enabled: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _setDown(true) : null,
        onTapCancel: () => _setDown(false),
        onTapUp: (_) => _setDown(false),
        onTap: on
            ? () {
                HapticFeedback.selectionClick();
                widget.onPressed!();
              }
            : null,
        child: Padding(
          // Größere Trefferfläche als das Schild selbst.
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            constraints: BoxConstraints(
              minWidth: widget.small ? 64 : 74,
              minHeight: h,
            ),
            transform: Matrix4.translationValues(0, pressed ? 1 : -1, 0),
            padding: const EdgeInsets.fromLTRB(13, 3, 9, 3),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(4),
                right: Radius.circular(7),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
                stops: const [0, .55, 1],
              ),
              border: Border(
                top: BorderSide(
                  color: on ? const Color(0xFFFFE2A8) : const Color(0xFF5A4C42),
                ),
              ),
              boxShadow: [
                if (!pressed)
                  BoxShadow(color: edge, offset: const Offset(0, 3)),
                if (!pressed)
                  const BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 6,
                    offset: Offset(0, 5),
                  ),
                if (on && widget.golden)
                  const BoxShadow(color: Color(0xCCFFC83A), blurRadius: 14),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -9,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on
                            ? const Color(0xFF7A4714)
                            : const Color(0xFF221B17),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.price,
                      style: TextStyle(
                        fontSize: widget.small ? 12 : 13,
                        fontWeight: FontWeight.w900,
                        color: text,
                      ),
                    ),
                    if (widget.caption.isNotEmpty)
                      Text(
                        widget.caption.toUpperCase(),
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .6,
                          color: text.withValues(alpha: .75),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grün umrandetes Schild für fertig gekaufte Upgrades.
class BoughtTag extends StatelessWidget {
  const BoughtTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: BoardColors.bought, width: 2),
      ),
      child: Text(
        '✓ $label',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: BoardColors.boughtText,
        ),
      ),
    );
  }
}

/// Aluminium-Lasche der Handy-Schublade.
class AluTab extends StatelessWidget {
  const AluTab({
    super.key,
    required this.open,
    required this.highlight,
    required this.onTap,
  });

  final bool open;
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.horizontal(left: Radius.circular(9));
    return Material(
      shape: const RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      elevation: 6,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF8C9399),
              Color(0xFFDFE3E6),
              Color(0xFFB9BFC4),
              Color(0xFF9AA1A7),
            ],
            stops: [0, .4, .7, 1],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          open
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_up,
                          size: 18,
                          color: const Color(0xFF2A2523),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          UpgradePanelStrings.title.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: Color(0xFF2A2523),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (highlight)
                  const Positioned(
                    top: 8,
                    right: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: BoardColors.boughtText,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0xAA7BD35A), blurRadius: 6),
                        ],
                      ),
                      child: SizedBox(width: 9, height: 9),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
