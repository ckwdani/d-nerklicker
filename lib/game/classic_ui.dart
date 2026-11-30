import 'package:material_ui/material_ui.dart';

import '../strings/game_screen.dart';
import '../strings/upgrade_panel.dart';
import 'config.dart';
import 'game_state.dart';
import 'genetics_lab.dart';
import 'upgrade_board.dart';

/// Classic presentation only. The screen supplies the same live counters.
class ClassicHeader extends StatelessWidget {
  const ClassicHeader({
    super.key,
    required this.satisfaction,
    required this.money,
    required this.stock,
  });

  final Widget satisfaction;
  final Widget money;
  final Widget stock;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF332B32),
            border: Border.all(color: const Color(0xFFF0BE78), width: 2.5),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(13),
              topRight: Radius.circular(8),
              bottomLeft: Radius.circular(7),
              bottomRight: Radius.circular(12),
            ),
            boxShadow: const [
              BoxShadow(color: Color(0xFF30232A), offset: Offset(2, 4)),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [satisfaction, _divider(), money, _divider(), stock],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _divider() => Container(
    width: 1,
    margin: const EdgeInsets.symmetric(vertical: 4),
    color: BoardColors.divider,
  );
}

class ClassicCounter extends StatelessWidget {
  const ClassicCounter({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.green = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool green;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: green ? BoardColors.boughtText : BoardColors.hint,
            ),
            const SizedBox(width: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: BoardColors.hint,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: BoardColors.description),
        ),
        const SizedBox(height: 7),
      ],
    ),
  );
}

class ClassicMeatCounter extends StatelessWidget {
  const ClassicMeatCounter({
    super.key,
    required this.meatLeft,
    required this.spits,
  });

  final double meatLeft;
  final int spits;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 3, 12, 3),
    decoration: BoxDecoration(
      color: const Color(0xE61B1512),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF6A5A50)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.kebab_dining, size: 18, color: Color(0xFFC98A4B)),
            const SizedBox(width: 6),
            Text(
              GameScreenStrings.spitStatus((meatLeft * 100).ceil(), spits),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: BoardColors.name,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 86,
          height: 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: meatLeft.clamp(0.0, 1.0),
              backgroundColor: const Color(0xFF3A302A),
              color: const Color(0xFFC98A4B),
            ),
          ),
        ),
      ],
    ),
  );
}

class ClassicFooter extends StatelessWidget {
  const ClassicFooter({
    super.key,
    required this.skin,
    required this.meat,
    required this.sound,
    required this.reset,
    this.upgrades,
  });

  final Widget skin;
  final Widget meat;
  final Widget sound;
  final Widget reset;
  final Widget? upgrades;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.bottomLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomLeft,
            child: constraints.maxWidth < 560 && constraints.maxHeight >= 82
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      meat,
                      const SizedBox(height: 4),
                      _controls(includeMeat: false),
                    ],
                  )
                : _controls(includeMeat: true),
          ),
        ),
      ),
    ),
  );

  Widget _controls({required bool includeMeat}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      skin,
      const SizedBox(width: 8),
      if (includeMeat) ...[meat, const SizedBox(width: 8)],
      sound,
      const SizedBox(width: 8),
      reset,
      if (upgrades != null) ...[const SizedBox(width: 8), upgrades!],
    ],
  );
}

class ClassicButton extends StatelessWidget {
  const ClassicButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xCC1B1512),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xFF6A5A50)),
      borderRadius: BorderRadius.circular(10),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: BoardColors.name),
            ),
          ),
        ),
      ),
    ),
  );
}

class ClassicPanel extends StatelessWidget {
  const ClassicPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xF21B1512),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: BoardColors.accent, width: 2),
    ),
    child: child,
  );
}

/// Reuses the original menu board, with no simulation or purchase state.
class ClassicUpgradeBoard extends StatefulWidget {
  const ClassicUpgradeBoard({
    super.key,
    required this.game,
    required this.onBuy,
    this.farmMode = false,
    this.chainMode = false,
    this.onClose,
  });

  final GameState game;
  final ValueChanged<String> onBuy;
  final bool farmMode;
  final bool chainMode;
  final VoidCallback? onClose;

  @override
  State<ClassicUpgradeBoard> createState() => _ClassicUpgradeBoardState();
}

class _ClassicUpgradeBoardState extends State<ClassicUpgradeBoard> {
  String? _expandedUpgrade;
  bool _subsOpen = false;

  GameState get game => widget.game;

  @override
  Widget build(BuildContext context) {
    var number = 0;
    List<Widget> rows(List<Upgrade> list) => [
      for (var i = 0; i < list.length; i++) ...[
        if (i > 0) const BoardDivider(),
        _card(list[i], '${++number}'),
      ],
    ];
    final children = <Widget>[];
    if (widget.farmMode) {
      children.addAll([
        BoardCategory(
          title: UpgradePanelStrings.categoryFarm,
          note: UpgradePanelStrings.articles(farmUpgrades.length),
          tone: BoardCategoryTone.green,
        ),
        ...rows(farmUpgrades),
        Padding(
          padding: const EdgeInsets.all(8),
          child: GeneticsEntryCard(
            levels: game.levels,
            onOpen: () => openGeneticsLab(context, game: game),
          ),
        ),
      ]);
    } else if (widget.chainMode) {
      children.addAll([
        BoardCategory(
          key: const ValueKey('chain-tier'),
          title: UpgradePanelStrings.categoryChain,
          note: UpgradePanelStrings.articles(chainUpgrades.length),
        ),
        ...rows(chainUpgrades),
      ]);
    } else {
      children.addAll([
        BoardCategory(
          title: UpgradePanelStrings.categoryShop,
          note: UpgradePanelStrings.articles(
            offeredStartUpgrades(game.levels).length,
          ),
        ),
        ...rows(offeredStartUpgrades(game.levels)),
        if (nextTierUnlocked(game.levels)) ...[
          BoardCategory(
            key: const ValueKey('next-tier'),
            title: UpgradePanelStrings.categoryNew,
            note: UpgradePanelStrings.fromLevel(nextTierUnlockLevel),
          ),
          ...rows(tierTwoUpgrades),
        ] else ...[
          const BoardCategory(
            title: UpgradePanelStrings.categoryNew,
            tone: BoardCategoryTone.locked,
          ),
          LockedCategory(
            condition: UpgradePanelStrings.allAtLevel(nextTierUnlockLevel),
          ),
        ],
        if (hasFarmland(game.levels)) ...[
          const BoardCategory(
            key: ValueKey('profi-tier'),
            title: UpgradePanelStrings.categoryPro,
            note: UpgradePanelStrings.proCondition,
            tone: BoardCategoryTone.green,
          ),
          ...rows(profiUpgrades),
        ] else ...[
          const BoardCategory(
            title: UpgradePanelStrings.categoryPro,
            tone: BoardCategoryTone.locked,
          ),
          const LockedCategory(condition: UpgradePanelStrings.proCondition),
        ],
        if (chainUnlocked(game.levels)) ...[
          const BoardCategory(
            key: ValueKey('chain-tier'),
            title: UpgradePanelStrings.categoryChain,
            note: UpgradePanelStrings.chainTitle,
          ),
          ...rows(chainUpgrades),
        ] else ...[
          const BoardCategory(
            title: UpgradePanelStrings.categoryChain,
            tone: BoardCategoryTone.locked,
          ),
          const LockedCategory(condition: UpgradePanelStrings.chainCondition),
        ],
      ]);
    }
    return AluFrame(
      child: Stack(
        children: [
          MenuBoard(
            title: widget.farmMode
                ? UpgradePanelStrings.farmTitle
                : widget.chainMode
                ? UpgradePanelStrings.chainTitle
                : UpgradePanelStrings.title,
            body: ListView(
              key: const ValueKey('upgrade-list'),
              padding: const EdgeInsets.only(bottom: 12),
              children: children,
            ),
          ),
          if (widget.onClose != null)
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Upgrades schließen',
                onPressed: widget.onClose,
                icon: const Icon(Icons.close, color: BoardColors.ink),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Upgrade upgrade, String number, {bool sub = false}) {
    final level = game.levelOf(upgrade.id);
    final maxed = upgrade.isMaxed(level);
    final golden = !maxed && upgrade.goldenLevel == level + 1;
    final now = upgrade.effect(game.config);
    final next = maxed
        ? now
        : upgrade.effect(buildConfig({...game.levels, upgrade.id: level + 1}));
    final row = MenuRow(
      key: ValueKey('upgrade-${upgrade.id}'),
      number: number,
      name: upgrade.name,
      icon: _icon(upgrade.id),
      level: level,
      maxLevel: upgrade.maxLevel,
      levelName: upgrade.levelName(level),
      levelNameKey: ValueKey('level-name-${upgrade.id}'),
      description: upgrade.description,
      effect: maxed ? now : UpgradePanelStrings.effectChange(now, next),
      hint: maxed ? null : upgrade.hintFor(level + 1),
      hintKey: golden ? ValueKey('golden-${upgrade.id}') : null,
      golden: golden,
      sub: sub,
      expanded: _expandedUpgrade == upgrade.id,
      onToggle: () => setState(() {
        _expandedUpgrade = _expandedUpgrade == upgrade.id ? null : upgrade.id;
      }),
      button: maxed
          ? BoughtTag(
              key: ValueKey('buy-${upgrade.id}'),
              label: upgrade.maxLevel == 1
                  ? UpgradePanelStrings.purchased
                  : UpgradePanelStrings.maxed,
            )
          : PriceTag(
              key: ValueKey('buy-${upgrade.id}'),
              price: formatEuro(upgrade.nextCost(level)),
              caption: golden
                  ? UpgradePanelStrings.goldCaption
                  : upgrade.maxLevel == 1
                  ? UpgradePanelStrings.buyCaption
                  : UpgradePanelStrings.levelCaption(level + 1),
              enabled: game.canBuyUpgrade(upgrade),
              golden: golden,
              small: sub,
              onPressed: () => widget.onBuy(upgrade.id),
            ),
    );
    final subs = cutterUpgrades.where((u) => u.parent == upgrade.id).toList();
    if (level == 0 || subs.isEmpty) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(37, 0, 8, 4),
          child: Material(
            color: const Color(0xFF241D19),
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              key: ValueKey('subs-${upgrade.id}'),
              onTap: () => setState(() => _subsOpen = !_subsOpen),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    Icon(
                      _subsOpen ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: BoardColors.accent,
                    ),
                    const Expanded(
                      child: Text(
                        UpgradePanelStrings.cutterTitle,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: BoardColors.name,
                        ),
                      ),
                    ),
                    if (!_subsOpen && subs.any(game.canBuyUpgrade))
                      const Icon(
                        Icons.circle,
                        size: 7,
                        color: BoardColors.boughtText,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_subsOpen) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(41, 0, 8, 4),
            child: Text(
              UpgradePanelStrings.cutterHint,
              style: TextStyle(fontSize: 11, color: BoardColors.description),
            ),
          ),
          for (var i = 0; i < subs.length; i++) ...[
            if (i > 0) const BoardDivider(indent: 37),
            _card(subs[i], String.fromCharCode(97 + i), sub: true),
          ],
        ],
      ],
    );
  }

  IconData _icon(String id) => switch (id) {
    'drehung' => Icons.autorenew,
    'heizung' => Icons.local_fire_department,
    'messer' || 'schneider_messer' => Icons.content_cut,
    'zutaten' => Icons.eco,
    'farmland' => Icons.grass,
    'behausung' => Icons.house_siding,
    'farmbesser' || 'schneider_tempo' => Icons.speed,
    'schneider' => Icons.precision_manufacturing,
    'schneider_qualitaet' => Icons.verified,
    'tierart' => Icons.pets,
    'dichte' => Icons.compress,
    'renovierung' => Icons.format_paint,
    'einkaeufer' => Icons.shopping_cart,
    'franchise' => Icons.map,
    'filialleiter' => Icons.badge,
    'marketing' => Icons.campaign,
    _ => Icons.upgrade,
  };
}
