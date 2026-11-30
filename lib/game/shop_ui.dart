import 'package:material_ui/material_ui.dart';

import '../strings/upgrade_panel.dart';
import 'config.dart';
import 'game_state.dart';
import 'genetics_lab.dart';
import 'shop_art.dart';

const shopBlue = Color(0xFF083273);
const shopRed = Color(0xFFB50813);
const shopInk = Color(0xFF17140D);

/// Reusable screwed-on sign housing for the header, counters and future panels.
class ShopFrame extends StatelessWidget {
  const ShopFrame({
    super.key,
    required this.child,
    this.paper = false,
    this.padding = const EdgeInsets.all(8),
  });

  final Widget child;
  final bool paper;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF42362B), width: 2),
        image: const DecorationImage(
          image: AssetImage('assets/images/shop/metal.png'),
          fit: BoxFit.fill,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xB3000000),
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: paper
                    ? const Color(0xFFF0E6D0)
                    : const Color(0xFFFFC900),
                image: DecorationImage(
                  image: AssetImage(
                    paper
                        ? 'assets/images/shop/paper.png'
                        : 'assets/images/shop/yellow.png',
                  ),
                  fit: BoxFit.fill,
                ),
                border: Border.all(color: const Color(0xFF6D5A33)),
              ),
              child: child,
            ),
            for (final alignment in [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: alignment,
                    child: Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF4F493D)),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE2DED1), Color(0xFF665E50)],
                        ),
                        boxShadow: const [
                          BoxShadow(color: Color(0x99000000), blurRadius: 1),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ShopHeader extends StatelessWidget {
  const ShopHeader({
    super.key,
    required this.name,
    required this.wide,
    required this.satisfaction,
    required this.money,
    required this.stock,
  });

  final String name;
  final bool wide;
  final Widget satisfaction;
  final Widget money;
  final Widget stock;

  Widget _brand() => ShopFrame(
    padding: const EdgeInsets.fromLTRB(8, 5, 8, 8),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final chefWidth = constraints.maxWidth * (wide ? .18 : .14);
        return Stack(
          children: [
            Positioned(
              left: 6,
              top: 3,
              bottom: 6,
              width: chefWidth,
              child: Image.asset(
                'assets/images/shop/chef.png',
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              right: 6,
              top: 3,
              bottom: 6,
              width: chefWidth,
              child: Transform.flip(
                flipX: true,
                child: Image.asset(
                  'assets/images/shop/chef.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              left: chefWidth + 4,
              right: chefWidth + 4,
              top: 1,
              bottom: h * .17,
              child: Column(
                children: [
                  Expanded(
                    flex: 6,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Text(
                        name.isEmpty ? 'DEIN LADEN' : "${name.toUpperCase()}'S",
                        key: const ValueKey('shop-name'),
                        style: const TextStyle(
                          fontSize: 94,
                          height: .93,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2,
                          color: shopRed,
                          shadows: [
                            Shadow(color: shopRed, offset: Offset(-1.3, 0)),
                            Shadow(color: shopRed, offset: Offset(1.3, 0)),
                            Shadow(color: shopRed, offset: Offset(0, -1.3)),
                            Shadow(color: shopRed, offset: Offset(0, 1.3)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: FittedBox(
                      child: Text(
                        'Dönerimbiss',
                        style: TextStyle(
                          fontSize: 66,
                          height: 1,
                          fontStyle: FontStyle.italic,
                          letterSpacing: -2,
                          fontWeight: FontWeight.w900,
                          color: shopBlue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              left: constraints.maxWidth * .17,
              right: constraints.maxWidth * .17,
              height: h * .18,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: shopBlue,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.elliptical(210, 32),
                  ),
                ),
                child: const Center(
                  child: FittedBox(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '★ ★ ★  Beste Döner  ★ ★ ★',
                        style: TextStyle(
                          color: Color(0xFFFFD536),
                          fontSize: 21,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 185, child: ShopFrame(child: satisfaction)),
          Expanded(flex: 645, child: _brand()),
          Expanded(
            flex: 170,
            child: ShopFrame(
              child: Column(
                children: [
                  Expanded(child: money),
                  const Divider(
                    height: 1,
                    indent: 8,
                    endIndent: 8,
                    color: shopInk,
                  ),
                  Expanded(child: stock),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Expanded(flex: 7, child: _brand()),
        Expanded(
          flex: 4,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ShopFrame(
                  padding: const EdgeInsets.all(3),
                  child: satisfaction,
                ),
              ),
              Expanded(
                child: ShopFrame(
                  padding: const EdgeInsets.all(3),
                  child: money,
                ),
              ),
              Expanded(
                child: ShopFrame(
                  padding: const EdgeInsets.all(3),
                  child: stock,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ShopCounter extends StatelessWidget {
  const ShopCounter({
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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: EdgeInsets.symmetric(
          horizontal: constraints.maxWidth < 150 ? 5 : 10,
          vertical: 4,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: constraints.maxHeight < 55 ? 24 : 37,
                color: green ? const Color(0xFF337720) : shopInk,
              ),
              const SizedBox(width: 7),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: constraints.maxHeight < 55 ? 24 : 40,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: shopInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.1,
                      color: shopInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same stamped yellow purchase button is used for every upgrade tier.
class ShopButton extends StatelessWidget {
  const ShopButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.small = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? .58 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(small ? 8 : 14),
            border: Border.all(
              color: const Color(0xFF65533A),
              width: small ? 1 : 3,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFE06B), Color(0xFFFFC600), Color(0xFFE8A400)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0xB3000000),
                offset: Offset(0, 3),
                blurRadius: 2,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(small ? 8 : 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: small ? 42 : 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: small ? 8 : 16,
                    vertical: small ? 6 : 9,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: small ? 17 : 24,
                          fontWeight: FontWeight.w900,
                          color: shopInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShopUpgradeBoard extends StatelessWidget {
  const ShopUpgradeBoard({
    super.key,
    required this.game,
    required this.onBuy,
    this.onClose,
    this.farmMode = false,
    this.chainMode = false,
    this.showUnlockHint = true,
  });
  final GameState game;
  final ValueChanged<String> onBuy;
  final VoidCallback? onClose;
  final bool farmMode;
  final bool chainMode;
  final bool showUnlockHint;

  static const _pictures = {
    'drehung': 'upgrade_rotation.png',
    'heizung': 'upgrade_heater.png',
    'messer': 'upgrade_knife.png',
  };

  Widget _card(Upgrade upgrade) {
    final level = game.levelOf(upgrade.id);
    final maxed = upgrade.isMaxed(level);
    final golden = !maxed && upgrade.goldenLevel == level + 1;
    final hint = maxed ? null : upgrade.hintFor(level + 1);
    final levelName = upgrade.levelName(level);
    final now = upgrade.effect(game.config);
    final next = upgrade.effect(
      buildConfig({...game.levels, upgrade.id: level + 1}),
    );
    final picture =
        upgrade.id == 'zutaten' && level < ShopArt.ingredientNames.length
        ? 'upgrade_ingredient_${ShopArt.ingredientNames[level.clamp(0, ShopArt.ingredientNames.length - 1)]}.png'
        : _pictures[upgrade.id];
    return Container(
      key: ValueKey('upgrade-${upgrade.id}'),
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 4),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E0D8),
        image: const DecorationImage(
          image: AssetImage('assets/images/shop/paper.png'),
          fit: BoxFit.cover,
          opacity: .25,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: golden ? const Color(0xFFE8A400) : const Color(0xFFFAF5EC),
          width: golden ? 3 : 1,
        ),
        boxShadow: golden
            ? const [BoxShadow(color: Color(0x99FFC83A), blurRadius: 14)]
            : const [
                BoxShadow(
                  color: Color(0x99000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 310;
          final purchase = ShopButton(
            key: ValueKey('buy-${upgrade.id}'),
            label: maxed
                ? (upgrade.maxLevel == 1
                      ? UpgradePanelStrings.purchased
                      : UpgradePanelStrings.allPurchased)
                : upgrade.maxLevel == 1
                ? UpgradePanelStrings.buy(formatEuro(upgrade.nextCost(level)))
                : UpgradePanelStrings.buyLevel(
                    level + 1,
                    formatEuro(upgrade.nextCost(level)),
                  ),
            onPressed: game.canBuyUpgrade(upgrade)
                ? () => onBuy(upgrade.id)
                : null,
            small: true,
          );
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: (constraints.maxWidth * .15).clamp(48.0, 100.0),
                  constraints: const BoxConstraints(minHeight: 78),
                  decoration: BoxDecoration(
                    color: const Color(0xFFBEB09A),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: picture != null
                      ? Image.asset(
                          'assets/images/shop/$picture',
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          switch (upgrade.id) {
                            'zutaten' => Icons.eco,
                            'farmland' => Icons.grass,
                            'farm' => Icons.agriculture,
                            'farmbesser' => Icons.speed,
                            'schneider' => Icons.precision_manufacturing,
                            'schneider_qualitaet' => Icons.verified,
                            'schneider_tempo' => Icons.speed,
                            'schneider_messer' => Icons.content_cut,
                            'premium' => Icons.workspace_premium,
                            'dichte' => Icons.compress,
                            'renovierung' => Icons.format_paint,
                            'einkaeufer' => Icons.shopping_cart,
                            _ => Icons.upgrade,
                          },
                          size: 32,
                          color: shopBlue,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              upgrade.name,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.05,
                                fontWeight: FontWeight.w900,
                                color: shopInk,
                              ),
                            ),
                          ),
                          if (!horizontal) const SizedBox(width: 3),
                          if (!horizontal)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: shopRed,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                UpgradePanelStrings.level(level),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      if (levelName != null)
                        Text(
                          levelName,
                          key: ValueKey('level-name-${upgrade.id}'),
                          style: const TextStyle(
                            color: shopBlue,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      Text(
                        upgrade.description,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.15,
                          color: shopInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        maxed
                            ? now
                            : UpgradePanelStrings.effectChange(now, next),
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.1,
                          color: Color(0xFF20571F),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          hint,
                          key: golden ? ValueKey('golden-${upgrade.id}') : null,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: golden ? const Color(0xFF865500) : shopBlue,
                          ),
                        ),
                      ],
                      if (!horizontal) ...[const SizedBox(height: 7), purchase],
                    ],
                  ),
                ),
                if (horizontal) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: (constraints.maxWidth * .29).clamp(105.0, 210.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          UpgradePanelStrings.level(level),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: shopRed,
                          ),
                        ),
                        const SizedBox(height: 4),
                        purchase,
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ShopFrame(
      paper: true,
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.fromLTRB(15, 8, 8, 8),
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/shop/yellow.png'),
                fit: BoxFit.fill,
              ),
              border: Border(bottom: BorderSide(color: shopRed, width: 8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    farmMode
                        ? UpgradePanelStrings.farmTitle
                        : chainMode
                        ? UpgradePanelStrings.chainTitle
                        : UpgradePanelStrings.title,
                    style: TextStyle(
                      fontSize: farmMode ? 28 : 40,
                      height: 1,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w900,
                      color: shopBlue,
                    ),
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    tooltip: 'Upgrades schließen',
                    onPressed: onClose,
                    icon: const Icon(Icons.close, color: shopBlue),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Material(
              color: shopRed,
              child: LayoutBuilder(
                builder: (context, constraints) => ListView(
                  key: const ValueKey('upgrade-list'),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  children: [
                    for (final upgrade
                        in farmMode
                            ? farmUpgrades
                            : chainMode
                            ? chainUpgrades
                            : [
                                ...offeredStartUpgrades(game.levels),
                                if (nextTierUnlocked(game.levels))
                                  ...tierTwoUpgrades,
                                if (hasFarmland(game.levels)) ...profiUpgrades,
                                if (chainUnlocked(game.levels))
                                  ...chainUpgrades,
                              ]) ...[
                      if (upgrade == profiUpgrades.first)
                        const Padding(
                          key: ValueKey('profi-tier'),
                          padding: EdgeInsets.all(10),
                          child: Text(
                            UpgradePanelStrings.proTitle,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      _card(upgrade),
                      if (game.levelOf(upgrade.id) > 0 &&
                          cutterUpgrades.any((sub) => sub.parent == upgrade.id))
                        ExpansionTile(
                          key: ValueKey('subs-${upgrade.id}'),
                          title: const Text(
                            UpgradePanelStrings.cutterTitle,
                            style: TextStyle(color: Colors.white),
                          ),
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(10),
                              child: Text(
                                UpgradePanelStrings.cutterHint,
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            for (final sub in cutterUpgrades)
                              if (sub.parent == upgrade.id) _card(sub),
                          ],
                        ),
                    ],
                    if (farmMode)
                      GeneticsEntryCard(
                        levels: game.levels,
                        onOpen: () => openGeneticsLab(context, game: game),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (showUnlockHint && !farmMode && !chainMode)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/shop/metal.png'),
                  fit: BoxFit.fill,
                ),
                border: Border(
                  top: BorderSide(color: Color(0xFFFAF5EC), width: 2),
                ),
              ),
              child: ShopUpgradeHint(game: game),
            ),
        ],
      ),
    );
  }
}

class ShopUpgradeHint extends StatelessWidget {
  const ShopUpgradeHint({super.key, required this.game, this.onStone = false});

  final GameState game;
  final bool onStone;

  @override
  Widget build(BuildContext context) => Text(
    nextTierUnlocked(game.levels)
        ? (hasFarmland(game.levels)
              ? UpgradePanelStrings.newlyUnlocked
              : UpgradePanelStrings.proUnlockHint)
        : UpgradePanelStrings.tierUnlockHint(nextTierUnlockLevel),
    key: nextTierUnlocked(game.levels) ? const ValueKey('next-tier') : null,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 13,
      height: 1.2,
      color: onStone ? const Color(0xFFFFF3DA) : shopInk,
      shadows: onStone
          ? const [Shadow(color: Colors.black, blurRadius: 4)]
          : null,
    ),
  );
}

class ShopFooter extends StatelessWidget {
  const ShopFooter({
    super.key,
    required this.meat,
    required this.skin,
    required this.sound,
    required this.reset,
    this.upgrades,
  });
  final Widget meat;
  final Widget skin;
  final Widget sound;
  final Widget reset;
  final Widget? upgrades;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/shop/fascia.png'),
          fit: BoxFit.fill,
        ),
        border: Border(
          top: BorderSide(color: Color(0xFF665A49), width: 5),
          bottom: BorderSide(color: shopRed, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              skin,
              const SizedBox(width: 8),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Row(
                      children: [
                        Expanded(flex: 5, child: meat),
                        const SizedBox(width: 10),
                        if (upgrades != null) ...[
                          upgrades!,
                          const SizedBox(width: 6),
                        ],
                        sound,
                        const SizedBox(width: 10),
                        Expanded(flex: 4, child: reset),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
