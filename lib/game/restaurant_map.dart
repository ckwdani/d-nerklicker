import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/restaurant_map.dart';
import 'config.dart';
import 'game_state.dart';

/// Farben der Standort-Arten.
const Color _cheapColor = Color(0xFF4E9A3A);
const Color _premiumColor = Color(0xFFE0A526);
const Color _contestedColor = Color(0xFFD0453A);
const Color _ink = Color(0xFF3B2F25);
const Color _sign = Color(0xFF253735);
const Color _gainText = Color(0xFF7BD35A);
const Color _lossText = Color(0xFFFF6B5B);
const LinearGradient _alu = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFFF3F3E6),
    Color(0xFF929B9B),
    Color(0xFFD9DDCF),
    Color(0xFF677475),
  ],
);

enum _PinShape { cheap, premium, contested, home, owned }

Color _kindColor(SiteKind k) => switch (k) {
  SiteKind.cheap => _cheapColor,
  SiteKind.premium => _premiumColor,
  SiteKind.contested => _contestedColor,
};

String _kindName(SiteKind k) => switch (k) {
  SiteKind.cheap => RestaurantMapText.kindCheap,
  SiteKind.premium => RestaurantMapText.kindPremium,
  SiteKind.contested => RestaurantMapText.kindContested,
};

/// Die Restaurantkarte: ein abgegriffener, laminierter Stadtplan an der
/// Imbisswand. Pins zeigen Standorte, ein angetippter Pin öffnet seine
/// Infokarte mit Kaufen-Knopf.
class RestaurantMap extends StatefulWidget {
  const RestaurantMap({
    super.key,
    required this.game,
    required this.frame,
    required this.onBuy,
    this.insets = EdgeInsets.zero,
    this.legendInset = 0,
  });

  final GameState game;
  final ValueListenable<int> frame;
  final void Function(String siteId) onBuy;

  /// Platz für HUD, Upgrade-Leiste und Knöpfe, den die Pins freilassen.
  final EdgeInsets insets;

  /// Abstand der Legende von links, damit sie neben dem Schild steht.
  final double legendInset;

  @override
  State<RestaurantMap> createState() => _RestaurantMapState();
}

class _RestaurantMapState extends State<RestaurantMap> {
  /// Angetippter Standort, `home` für die Stammbude, `null` = keine Karte.
  String? _selected;

  static const _home = 'home';

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _CityPainter())),
        Positioned.fill(
          child: Padding(
            padding: widget.insets,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.only(left: widget.legendInset),
                  child: Center(child: _legend()),
                ),
                const SizedBox(height: 8),
                Expanded(child: _pins(game)),
              ],
            ),
          ),
        ),
        if (_selected != null)
          Positioned(
            left: 8,
            right: 8,
            bottom: widget.insets.bottom,
            child: Center(child: _infoCard()),
          ),
      ],
    );
  }

  Widget _pins(GameState game) {
    return LayoutBuilder(
      builder: (context, box) {
        // Pins bleiben mit Rand im Feld, damit Namen nicht abgeschnitten werden.
        Offset at(double x, double y) =>
            Offset(40 + x * (box.maxWidth - 80), 50 + y * (box.maxHeight - 90));
        return Stack(
          clipBehavior: Clip.none,
          children: [
            _pinAt(
              at(homeSiteX, homeSiteY),
              key: const ValueKey('site-home'),
              label: RestaurantMapText.home,
              semantics: RestaurantMapText.home,
              shape: _PinShape.home,
              selected: _selected == _home,
              onTap: () => setState(() => _selected = _home),
            ),
            for (final s in restaurantSites)
              _pinAt(
                at(s.x, s.y),
                key: ValueKey('site-${s.id}'),
                label: s.name,
                semantics: RestaurantMapText.pinLabel(
                  s.name,
                  _kindName(s.kind),
                  game.ownsSite(s.id),
                ),
                shape: game.ownsSite(s.id)
                    ? _PinShape.owned
                    : switch (s.kind) {
                        SiteKind.cheap => _PinShape.cheap,
                        SiteKind.premium => _PinShape.premium,
                        SiteKind.contested => _PinShape.contested,
                      },
                site: s,
                selected: _selected == s.id,
                onTap: () => setState(() => _selected = s.id),
              ),
          ],
        );
      },
    );
  }

  Widget _legend() {
    Widget item(_PinShape shape, String t) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            height: 20,
            child: CustomPaint(painter: _PinPainter(shape: shape, scale: 0.42)),
          ),
          const SizedBox(width: 4),
          Text(
            t,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 5, 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF6EFD9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFB9A97F)),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), offset: Offset(2, 3)),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(_PinShape.home, RestaurantMapText.home),
          item(_PinShape.cheap, RestaurantMapText.legendCheap),
          item(_PinShape.premium, RestaurantMapText.legendPremium),
          item(_PinShape.contested, RestaurantMapText.legendContested),
          item(_PinShape.owned, RestaurantMapText.owned),
          const SizedBox(width: 6),
          ValueListenableBuilder<int>(
            valueListenable: widget.frame,
            builder: (context, _, _) {
              final total = widget.game.branchIncome;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: total < 0 ? const Color(0xFF3A1A16) : _sign,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: total < 0
                        ? _contestedColor
                        : const Color(0xFF9FBEA5),
                    width: 2,
                  ),
                ),
                child: Text(
                  RestaurantMapText.total(total),
                  key: const ValueKey('branch-total'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: total < 0 ? _lossText : _gainText,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _pinAt(
    Offset p, {
    required Key key,
    required String label,
    required String semantics,
    required _PinShape shape,
    required VoidCallback onTap,
    bool selected = false,
    RestaurantSite? site,
  }) {
    const w = 120.0, pinH = 54.0;
    return Positioned(
      left: p.dx - w / 2,
      top: p.dy - pinH,
      width: w,
      child: Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 90,
                height: pinH,
                child: CustomPaint(
                  painter: _PinPainter(shape: shape, selected: selected),
                ),
              ),
              if (site != null && widget.game.ownsSite(site.id))
                ValueListenableBuilder<int>(
                  valueListenable: widget.frame,
                  builder: (context, _, _) => _incomeTag(site),
                )
              else
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: shape == _PinShape.home
                        ? const Color(0xFFC8452C)
                        : const Color(0xE6F6EFD9),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    shape == _PinShape.home ? label.toUpperCase() : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: shape == _PinShape.home ? 1 : 0,
                      color: shape == _PinShape.home
                          ? const Color(0xFFFFF3D0)
                          : const Color(0xFF3B2F25),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ertragsschild unter einer eigenen Filiale, bei umkämpften mit Balken
  /// bis zum vollen Gewinn.
  Widget _incomeTag(RestaurantSite site) {
    final game = widget.game;
    final v = game.siteIncome(site);
    final loss = v < 0;
    final ramp = site.rampTime * game.config.branchRampFactor;
    final age = game.restaurants[site.id] ?? 0;
    final progress = ramp > 0 ? (age / ramp).clamp(0.0, 1.0) : 1.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 3),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: loss ? const Color(0xFF3A1A16) : _sign,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: loss ? _contestedColor : const Color(0xFF9FBEA5),
            ),
          ),
          child: Text(
            RestaurantMapText.perSecond(v),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: loss ? _lossText : _gainText,
            ),
          ),
        ),
        if (progress < 1)
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 60,
            height: 5,
            color: const Color(0xFF3A1A16),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress,
              child: Container(color: _gainText),
            ),
          ),
        Text(
          site.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Color(0xFF3B2F25),
          ),
        ),
      ],
    );
  }

  Widget _infoCard() {
    final game = widget.game;
    final id = _selected!;
    final site = id == _home ? null : siteById(id);
    final owned = site == null || game.ownsSite(site.id);
    final color = site == null
        ? const Color(0xFFC8452C)
        : _kindColor(site.kind);
    final chip = site == null
        ? RestaurantMapText.home
        : owned
        ? RestaurantMapText.owned
        : _kindName(site.kind);
    return Container(
      key: const ValueKey('site-info'),
      constraints: const BoxConstraints(maxWidth: 330),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: _alu,
        border: Border.all(color: const Color(0xFF42494A), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xAA1B1512), offset: Offset(4, 6)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1916),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color, width: 2),
        ),
        child: ValueListenableBuilder<int>(
          valueListenable: widget.frame,
          builder: (context, _, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      color: color,
                      child: Text(
                        chip.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: Color(0xFFFFF3D0),
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: RestaurantMapText.close,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFFBFAF96),
                      ),
                      onPressed: () => setState(() => _selected = null),
                    ),
                  ],
                ),
                Text(
                  site?.name ?? RestaurantMapText.home,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFF3D0),
                  ),
                ),
                Text(
                  site == null
                      ? RestaurantMapText.homeInfo
                      : RestaurantMapText.flavor(site.id),
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFFD9CBB4),
                  ),
                ),
                if (site != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    color: const Color(0xFF15110F),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _incomeLine(site),
                          key: const ValueKey('site-income'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color:
                                game.ownsSite(site.id) &&
                                    game.siteIncome(site) < 0
                                ? _lossText
                                : _gainText,
                          ),
                        ),
                        if (site.kind == SiteKind.contested) ...[
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 46,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _RampPainter(
                                site: site,
                                config: game.config,
                                age: game.restaurants[site.id],
                              ),
                            ),
                          ),
                          if (owned &&
                              (game.restaurants[site.id] ?? 0) <
                                  site.rampTime * game.config.branchRampFactor)
                            Text(
                              RestaurantMapText.rampLeft(
                                site.rampTime * game.config.branchRampFactor -
                                    (game.restaurants[site.id] ?? 0),
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFBFAF96),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                  if (!owned) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey('site-buy'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF0A43A),
                          foregroundColor: const Color(0xFF2A1A0E),
                          disabledBackgroundColor: const Color(0xFF4A3B33),
                          disabledForegroundColor: const Color(0xFFBFAF96),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: game.canBuySite(site)
                            ? () => widget.onBuy(site.id)
                            : null,
                        child: Text(
                          '${RestaurantMapText.buy} · '
                          '${RestaurantMapText.price(site.cost)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  String _incomeLine(RestaurantSite site) {
    final game = widget.game;
    final c = game.config;
    if (game.ownsSite(site.id)) {
      return RestaurantMapText.perSecond(game.siteIncome(site));
    }
    final start = site.startIncome;
    if (start != null && site.rampTime > 0) {
      return RestaurantMapText.ramp(
        site.incomeAt(0, incomeFactor: c.branchIncomeFactor),
        site.incomeAt(double.infinity, incomeFactor: c.branchIncomeFactor),
        site.rampTime * c.branchRampFactor,
      );
    }
    return RestaurantMapText.perSecond(
      site.incomeAt(0, incomeFactor: c.branchIncomeFactor),
    );
  }
}

/// Zeichnet den laminierten Stadtplan: Papier, Viertel, Fluss, Park,
/// Bahn, Straßen, gedruckte Viertelnamen und Gebrauchsspuren.
class _CityPainter extends CustomPainter {
  const _CityPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFEFE6CF));
    final rng = math.Random(7);
    // Papierkörnung
    final grain = Paint()..color = const Color(0xFFE2D6B8);
    for (var i = 0; i < (w * h / 900).clamp(0, 2500); i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * w, rng.nextDouble() * h),
        0.8,
        grain,
      );
    }
    // Viertel-Tönungen
    void tint(Rect r, int c) => canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(30)),
      Paint()..color = Color(c),
    );
    tint(Rect.fromLTWH(w * 0.55, h * 0.45, w * 0.3, h * 0.2), 0xFFE7D3C9);
    tint(Rect.fromLTWH(w * 0.16, h * 0.22, w * 0.3, h * 0.2), 0xFFE9DDBF);
    tint(Rect.fromLTWH(w * 0.68, h * 0.68, w * 0.32, h * 0.25), 0xFFDCDCD2);
    // Häuserblöcke
    final block = Paint()..color = const Color(0xFFE1D3B2);
    final blockEdge = Paint()
      ..color = const Color(0xFFCDBD97)
      ..style = PaintingStyle.stroke;
    const step = 52.0;
    for (var y = 10.0; y < h; y += step) {
      for (var x = 10.0; x < w; x += step) {
        if (rng.nextDouble() < 0.25) continue;
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, step - 16, step - 16),
          const Radius.circular(3),
        );
        canvas.drawRRect(r, block);
        canvas.drawRRect(r, blockEdge);
      }
    }
    // Stadtpark
    final park = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.04, h * 0.40, w * 0.22, h * 0.14),
      const Radius.circular(40),
    );
    canvas.drawRRect(park, Paint()..color = const Color(0xFFB9D49A));
    canvas.drawRRect(
      park,
      Paint()
        ..color = const Color(0xFF88A86A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
        Offset(
          w * (0.06 + rng.nextDouble() * 0.18),
          h * (0.42 + rng.nextDouble() * 0.10),
        ),
        6,
        Paint()..color = const Color(0xFF7FA35C),
      );
    }
    // Fluss
    final river = Path()
      ..moveTo(w * 0.30, -10)
      ..cubicTo(w * 0.38, h * 0.25, w * 0.62, h * 0.30, w * 0.50, h * 0.50)
      ..cubicTo(w * 0.40, h * 0.68, w * 0.30, h * 0.80, w * 0.36, h + 10);
    Paint stroke(int c, double width) => Paint()
      ..color = Color(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(river, stroke(0xFF7FB4C8, 40));
    canvas.drawPath(river, stroke(0xFFA7D0DE, 26));
    // Straßen
    final main = [
      Path()
        ..moveTo(0, h * 0.62)
        ..lineTo(w, h * 0.66),
      Path()
        ..moveTo(w * 0.62, 0)
        ..lineTo(w * 0.58, h),
      Path()
        ..moveTo(0, h * 0.27)
        ..quadraticBezierTo(w * 0.5, h * 0.20, w, h * 0.30),
      Path()
        ..moveTo(w * 0.05, h)
        ..lineTo(w * 0.46, h * 0.62),
    ];
    final side = [
      Path()
        ..moveTo(w * 0.22, 0)
        ..lineTo(w * 0.24, h),
      Path()
        ..moveTo(0, h * 0.86)
        ..lineTo(w, h * 0.84),
      Path()
        ..moveTo(w * 0.82, 0)
        ..lineTo(w * 0.86, h),
      Path()
        ..moveTo(w * 0.30, h * 0.45)
        ..lineTo(w, h * 0.47),
    ];
    for (final r in side) {
      canvas.drawPath(r, stroke(0xFFB9AD92, 8));
    }
    for (final r in side) {
      canvas.drawPath(r, stroke(0xFFFBF7EC, 5));
    }
    for (final r in main) {
      canvas.drawPath(r, stroke(0xFFB9AD92, 18));
    }
    for (final r in main) {
      canvas.drawPath(r, stroke(0xFFFBF7EC, 13));
    }
    // Bahn
    final rail = Path()
      ..moveTo(w, h * 0.40)
      ..quadraticBezierTo(w * 0.8, h * 0.52, w * 0.66, h * 0.55)
      ..lineTo(w * 0.52, h * 0.56);
    canvas.drawPath(rail, stroke(0xFF5A4E44, 5)..strokeCap = StrokeCap.butt);
    final metrics = rail.computeMetrics();
    for (final m in metrics) {
      for (var d = 0.0; d < m.length; d += 16) {
        canvas.drawPath(
          m.extractPath(d, d + 8),
          stroke(0xFFEFE6CF, 2)..strokeCap = StrokeCap.butt,
        );
      }
    }
    // Gedruckte Viertelnamen
    const names = RestaurantMapText.districts;
    const spots = [
      Offset(0.31, 0.25),
      Offset(0.72, 0.50),
      Offset(0.84, 0.72),
      Offset(0.14, 0.92),
      Offset(0.15, 0.37),
    ];
    for (var i = 0; i < names.length && i < spots.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: names[i],
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
            color: Color(0xD97A6A52),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(spots[i].dx * w, spots[i].dy * h) -
            Offset(tp.width / 2, tp.height / 2),
      );
    }
    // Knickfalten, Kaffeering, Fettflecken
    final crease = Paint()
      ..color = const Color(0xFFD6CAA9)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(w / 2, 0), Offset(w / 2, h), crease);
    canvas.drawLine(Offset(0, h / 2), Offset(w, h / 2), crease);
    canvas.drawCircle(Offset(w * 0.86, h * 0.9), 34, stroke(0x40B48A55, 3));
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * w, rng.nextDouble() * h),
        14 + rng.nextDouble() * 22,
        Paint()..color = const Color(0x18A8782E),
      );
    }
    // Vignette und Laminat-Glanz
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: const [Color(0x006B4E2A), Color(0x596B4E2A)],
          stops: const [0.65, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x00FFFFFF), Color(0x47FFFFFF), Color(0x00FFFFFF)],
          stops: [0.3, 0.42, 0.55],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_CityPainter old) => false;
}

/// Pins: Reißzwecke (günstig), goldene Raute (teuer), roter Stern mit
/// gekreuzten Klingen (umkämpft), rotes Häuschen (Stammbude) und
/// Mini-Alu-Schild mit Kugelschreiberkreis (eigene Filiale).
/// Die Spitze sitzt unten in der Mitte.
class _PinPainter extends CustomPainter {
  const _PinPainter({
    required this.shape,
    this.selected = false,
    this.scale = 1,
  });

  final _PinShape shape;
  final bool selected;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height - 4 * scale);
    canvas.scale(scale * (selected ? 1.2 : 1));
    final shadow = Paint()..color = const Color(0x40000000);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 26, height: 8),
      shadow,
    );
    Paint fill(int c) => Paint()..color = Color(c);
    Paint line(int c, double w) => Paint()
      ..color = Color(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    switch (shape) {
      case _PinShape.cheap:
        canvas.drawLine(
          Offset.zero,
          const Offset(0, -10),
          line(0xFF8A8F8C, 2.5),
        );
        canvas.drawCircle(const Offset(0, -20), 13, fill(0xFF4E9A3A));
        canvas.drawCircle(const Offset(0, -20), 13, line(0xFF2E5E22, 2));
        canvas.drawCircle(const Offset(-4, -24), 3, fill(0xFFA6D98A));
        _text(canvas, '€', const Offset(0, -20), 14, 0xFFFFFFFF);
      case _PinShape.premium:
        canvas.drawPath(
          Path()
            ..moveTo(-6, -2)
            ..lineTo(6, -2)
            ..lineTo(0, -8)
            ..close(),
          fill(0xFF9C7417),
        );
        final d = Path()
          ..moveTo(0, -41)
          ..lineTo(17, -23)
          ..lineTo(0, -5)
          ..lineTo(-17, -23)
          ..close();
        canvas.drawPath(d, fill(0xFFE0A526));
        canvas.drawPath(
          Path()
            ..moveTo(0, -41)
            ..lineTo(17, -23)
            ..lineTo(0, -23)
            ..close(),
          fill(0xFFFFE38A),
        );
        canvas.drawPath(d, line(0xFF8A6512, 2));
        _text(canvas, '€€€', const Offset(0, -21), 9, 0xFF4A3305);
      case _PinShape.contested:
        canvas.drawLine(
          Offset.zero,
          const Offset(0, -8),
          line(0xFF8A8F8C, 2.5),
        );
        final star = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? 18.0 : 11.0;
          final a = -math.pi / 2 + i * math.pi / 8;
          final p = Offset(math.cos(a) * r, -24 + math.sin(a) * r);
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
        canvas.drawPath(star, fill(0xFFD0453A));
        canvas.drawPath(star, line(0xFF7E1F18, 2));
        final x = line(0xFFFFF3D0, 3)..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(-6, -30), const Offset(6, -18), x);
        canvas.drawLine(const Offset(6, -30), const Offset(-6, -18), x);
      case _PinShape.home:
        final house = Path()
          ..moveTo(-20, -4)
          ..lineTo(20, -4)
          ..lineTo(20, -26)
          ..lineTo(0, -40)
          ..lineTo(-20, -26)
          ..close();
        canvas.drawPath(house, fill(0xFFC8452C));
        canvas.drawPath(
          Path()
            ..moveTo(-23, -25)
            ..lineTo(0, -42)
            ..lineTo(23, -25),
          line(0xFFF0BE78, 4),
        );
        canvas.drawPath(house, line(0xFF5E1A12, 2));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -17), width: 8, height: 20),
            const Radius.circular(4),
          ),
          fill(0xFFB8682E),
        );
      case _PinShape.owned:
        if (scale >= 1) {
          canvas.save();
          canvas.rotate(-0.12);
          canvas.drawOval(
            Rect.fromCenter(
              center: const Offset(0, -22),
              width: 84,
              height: 56,
            ),
            line(0xFF2B4C9B, 2.5),
          );
          canvas.restore();
        }
        canvas.drawRect(const Rect.fromLTWH(-2, -12, 4, 12), fill(0xFF677475));
        final frame = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, -27), width: 44, height: 32),
          const Radius.circular(4),
        );
        canvas.drawRRect(frame, fill(0xFFB8BEB6));
        canvas.drawRRect(frame, line(0xFF42494A, 2));
        final core = RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, -27), width: 34, height: 22),
          const Radius.circular(2),
        );
        canvas.drawRRect(core, fill(0xFF253735));
        canvas.drawRRect(core, line(0xFF9FBEA5, 1.5));
        // Laden-Symbol: Markise und Tür
        canvas.drawRect(const Rect.fromLTWH(-10, -34, 20, 5), fill(0xFFFFF3D0));
        canvas.drawRect(
          const Rect.fromLTWH(-8, -29, 16, 9),
          line(0xFFFFF3D0, 1.5),
        );
    }
    if (selected && shape != _PinShape.owned) {
      // Doppelt gezogene Kugelschreiberschleife.
      final pen = line(0xFF2B4C9B, 2.2);
      for (var k = 0; k < 2; k++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(k * 2.0, -22 + k * 1.5),
            width: 70 - k * 4,
            height: 54 + k * 3,
          ),
          pen,
        );
      }
    }
    canvas.restore();
  }

  void _text(Canvas canvas, String t, Offset c, double size, int color) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: Color(color),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.shape != shape || old.selected != selected || old.scale != scale;
}

/// Mini-Kurve für umkämpfte Standorte: rot unter der Nulllinie, grün
/// darüber, mit Punkt für „jetzt“ bei eigenen Filialen.
class _RampPainter extends CustomPainter {
  _RampPainter({required this.site, required this.config, this.age});

  final RestaurantSite site;
  final GameConfig config;
  final double? age;

  @override
  void paint(Canvas canvas, Size size) {
    final ramp = site.rampTime * config.branchRampFactor;
    final total = ramp * 1.25;
    double f(double t) => site.incomeAt(
      t,
      incomeFactor: config.branchIncomeFactor,
      rampFactor: config.branchRampFactor,
    );
    final lo = math.min(0.0, f(0)), hi = math.max(0.0, f(total));
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    const pad = 12.0;
    final h = size.height - pad;
    double y(double v) => h - (v - lo) / span * (h - 4) - 2;
    final zero = y(0);
    final dash = Paint()
      ..color = const Color(0xFF5A4E44)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, zero), Offset(x + 4, zero), dash);
    }
    Offset pt(int i, int n) {
      final t = total * i / n;
      return Offset(size.width * i / n, y(f(t)));
    }

    const n = 40;
    for (var i = 0; i < n; i++) {
      final a = pt(i, n), b = pt(i + 1, n);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = (a.dy + b.dy) / 2 > zero
              ? const Color(0xFFFF6B5B)
              : const Color(0xFF7BD35A)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
    final a = age;
    if (a != null) {
      final x = size.width * math.min(1.0, a / total);
      canvas.drawCircle(
        Offset(x, y(f(a))),
        4,
        Paint()..color = const Color(0xFFFFF3D0),
      );
    }
    void label(String t, double x, TextAlign align) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: const TextStyle(fontSize: 9, color: Color(0xFFBFAF96)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = align == TextAlign.right ? x - tp.width : x;
      tp.paint(canvas, Offset(dx, size.height - tp.height));
    }

    label(RestaurantMapText.now, 0, TextAlign.left);
    label(deDuration(ramp), size.width * ramp / total, TextAlign.right);
  }

  @override
  bool shouldRepaint(_RampPainter old) =>
      old.age != age || old.config != config || old.site != site;
}
