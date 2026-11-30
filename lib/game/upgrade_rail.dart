import 'package:material_ui/material_ui.dart';

import '../strings/upgrade_panel.dart';
import 'config.dart';
import 'game_state.dart';
import 'shop_art.dart';
import 'shop_ui.dart';
import 'upgrade_board.dart';

/// Upgrades, die gerade angeboten werden: im Laden, auf der Farm oder in der
/// Restaurant-Kette. Gleiche Reihenfolge wie im großen Upgrade-Menü.
List<Upgrade> offeredUpgrades(
  GameState game, {
  bool farmMode = false,
  bool chainMode = false,
}) => farmMode
    ? farmUpgrades
    : chainMode
    ? chainUpgrades
    : [
        ...offeredStartUpgrades(game.levels),
        if (nextTierUnlocked(game.levels)) ...tierTwoUpgrades,
        if (hasFarmland(game.levels)) ...profiUpgrades,
        if (chainUnlocked(game.levels)) ...chainUpgrades,
      ];

/// Symbol für ein Upgrade ohne eigenes Foto.
IconData upgradeIcon(String id) => switch (id) {
  'drehung' => Icons.rotate_right,
  'heizung' => Icons.local_fire_department,
  'heizung_zweiseitig' => Icons.whatshot,
  'messer' => Icons.content_cut,
  'zutaten' => Icons.eco,
  'farmland' => Icons.grass,
  'farm' => Icons.agriculture,
  'behausung' => Icons.home_work,
  'farmbesser' => Icons.speed,
  'farm_trucks' => Icons.local_shipping,
  'schneider' => Icons.precision_manufacturing,
  'schneider_qualitaet' => Icons.verified,
  'schneider_tempo' => Icons.speed,
  'schneider_messer' => Icons.content_cut,
  'premium' => Icons.workspace_premium,
  'dichte' => Icons.compress,
  'renovierung' => Icons.format_paint,
  'einkaeufer' => Icons.shopping_cart,
  _ => Icons.upgrade,
};

/// Kurzer Preis für schmale Knöpfe: 19,97 € · 317 € · 2,0 Tsd. € · 4,5 Mio. €.
String compactEuro(double v) {
  String one(double x) => x.toStringAsFixed(1).replaceAll('.', ',');
  if (v < 100) return '${v.toStringAsFixed(2).replaceAll('.', ',')} €';
  if (v < 1e3) return '${v.toStringAsFixed(0)} €';
  if (v < 1e6) return '${one(v / 1e3)} Tsd. €';
  if (v < 1e9) return '${one(v / 1e6)} Mio. €';
  return '${one(v / 1e9)} Mrd. €';
}

/// Upgrade-Leiste rechts am Handy: je Upgrade eine Kachel mit Bild, Stufe
/// und Preis. Ein Tipp kauft, wenn das Geld reicht, sonst öffnet sich das
/// große Menü mit allen Details. Oben öffnet „Alle“ das große Menü.
class UpgradeRail extends StatelessWidget {
  const UpgradeRail({
    super.key,
    required this.game,
    required this.onBuy,
    required this.onOpenBoard,
    this.classic = false,
    this.farmMode = false,
    this.chainMode = false,
  });

  final GameState game;
  final ValueChanged<String> onBuy;
  final VoidCallback onOpenBoard;

  /// Comic-Look statt Fotolook.
  final bool classic;
  final bool farmMode;
  final bool chainMode;

  static const _pictures = {
    'drehung': 'upgrade_rotation.png',
    'heizung': 'upgrade_heater.png',
    'messer': 'upgrade_knife.png',
  };

  String? _picture(Upgrade u, int level) {
    if (classic) return null;
    if (u.id == 'zutaten' && level < ShopArt.ingredientNames.length) {
      final i = level.clamp(0, ShopArt.ingredientNames.length - 1);
      return 'upgrade_ingredient_${ShopArt.ingredientNames[i]}.png';
    }
    return _pictures[u.id];
  }

  @override
  Widget build(BuildContext context) {
    final list = offeredUpgrades(
      game,
      farmMode: farmMode,
      chainMode: chainMode,
    );
    final title = farmMode
        ? UpgradePanelStrings.railFarm
        : chainMode
        ? UpgradePanelStrings.railChain
        : UpgradePanelStrings.title;
    return Container(
      key: const ValueKey('upgrade-rail'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: classic
              ? const [Color(0xFF2A2523), BoardColors.board]
              : BoardColors.aluStops.sublist(0, 4),
        ),
        border: Border(
          left: BorderSide(
            color: classic ? BoardColors.accentDark : const Color(0xFF5E666B),
            width: 3,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 10,
            offset: Offset(-3, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(title),
          Expanded(
            child: ListView.builder(
              key: const ValueKey('upgrade-rail-list'),
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
              itemCount: list.length,
              itemBuilder: (context, i) => _tile(list[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Material(
    color: classic ? BoardColors.signRed : shopBlue,
    child: InkWell(
      key: const ValueKey('upgrade-tab'),
      onTap: onOpenBoard,
      child: Semantics(
        button: true,
        label: UpgradePanelStrings.railOpenAll,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    fontStyle: classic ? FontStyle.normal : FontStyle.italic,
                    color: classic ? Colors.white : const Color(0xFFFFD73B),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.open_in_full,
                    size: 12,
                    color: Color(0xFFFFE9B0),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      UpgradePanelStrings.railAll,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFFE9B0),
                      ),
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

  Widget _tile(Upgrade u) {
    final level = game.levelOf(u.id);
    final maxed = u.isMaxed(level);
    final cost = maxed ? 0.0 : u.nextCost(level);
    final canBuy = !maxed && game.canBuyUpgrade(u);
    final golden = !maxed && u.goldenLevel == level + 1;
    final picture = _picture(u, level);
    final face = classic ? BoardColors.boardGlow : const Color(0xFFE6E0D8);
    final ink = classic ? BoardColors.name : shopInk;
    final priceBg = maxed
        ? (classic ? BoardColors.bought : const Color(0xFF4F8F3A))
        : canBuy
        ? (classic ? BoardColors.accent : const Color(0xFFFFC21A))
        : (classic ? const Color(0xFF3A3330) : const Color(0xFFB9B4AC));
    final priceInk = maxed
        ? Colors.white
        : canBuy
        ? BoardColors.ink
        : (classic ? BoardColors.muted : const Color(0xFF5B5750));
    final label = maxed ? UpgradePanelStrings.maxed : compactEuro(cost);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Tooltip(
        message: '${u.name}\n${u.effect(game.config)}',
        triggerMode: TooltipTriggerMode.longPress,
        child: Semantics(
          button: true,
          enabled: canBuy,
          label: maxed
              ? '${u.name}, ${UpgradePanelStrings.level(level)}, '
                    '${UpgradePanelStrings.allPurchased}'
              : '${u.name}, ${UpgradePanelStrings.level(level)}, '
                    '${UpgradePanelStrings.buyLevel(level + 1, formatEuro(cost))}',
          excludeSemantics: true,
          child: Material(
            color: face,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: golden
                    ? BoardColors.gold
                    : canBuy
                    ? (classic ? BoardColors.accent : const Color(0xFFE8A400))
                    : (classic ? BoardColors.divider : const Color(0xFFFAF5EC)),
                width: golden || canBuy ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            elevation: canBuy ? 3 : 1,
            child: InkWell(
              key: ValueKey('rail-${u.id}'),
              onTap: canBuy ? () => onBuy(u.id) : onOpenBoard,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: 1.25,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: classic
                                  ? BoardColors.board
                                  : const Color(0xFFBEB09A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: picture != null
                                  ? Image.asset(
                                      'assets/images/shop/$picture',
                                      fit: BoxFit.cover,
                                    )
                                  : FittedBox(
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Icon(
                                          upgradeIcon(u.id),
                                          color: classic
                                              ? BoardColors.accent
                                              : shopBlue,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: classic ? BoardColors.signRed : shopRed,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '$level',
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.1,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    _RailName(u.name, color: ink),
                    const SizedBox(height: 3),
                    Container(
                      key: ValueKey('rail-price-${u.id}'),
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: priceBg,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: priceInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Name unter dem Bild: zwei Zeilen, die Schrift wird so klein, dass auch
/// das längste Wort (z. B. „Automatischer“) ohne Trennung passt.
class _RailName extends StatelessWidget {
  const _RailName(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const base = 9.0;
      final scaler = MediaQuery.textScalerOf(context);
      var widest = 0.0;
      for (final word in text.split(RegExp(r'[\s-]+'))) {
        final painter = TextPainter(
          text: TextSpan(
            text: word,
            style: const TextStyle(fontSize: base, fontWeight: FontWeight.w800),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        if (painter.width > widest) widest = painter.width;
        painter.dispose();
      }
      final size = widest > constraints.maxWidth && widest > 0
          ? (base * constraints.maxWidth / widest).clamp(6.5, base)
          : base;
      return Text(
        text,
        maxLines: 2,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size,
          height: 1.05,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      );
    },
  );
}
