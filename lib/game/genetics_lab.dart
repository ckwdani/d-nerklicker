import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../strings/genetics.dart';
import 'config/genetics.dart';
import 'game_state.dart';

/// Farben des Labors: kühles Petrol statt Grillorange.
abstract final class _Lab {
  static const bg = Color(0xFF0C1719);
  static const bg2 = Color(0xFF12262A);
  static const panel = Color(0xF2102023);
  static const line = Color(0xFF2A4A4F);
  static const accent = Color(0xFF5FE3C0);
  static const accentDim = Color(0xFF2E7F6C);
  static const text = Color(0xFFE6F4F1);
  static const muted = Color(0xFF8FB0AB);
  static const lockedText = Color(0xFF5E7774);
  static const warn = Color(0xFFF0A23A);
  static const gold = Color(0xFFFFD34D);
}

IconData _traitIcon(String id) => switch (id) {
  'marmorierung' => Icons.texture,
  'doppelmuskel' => Icons.fitness_center,
  'saftdruesen' => Icons.water_drop,
  'goldfett' => Icons.auto_awesome,
  'schnellwuchs' => Icons.fast_forward,
  'vielfrass' => Icons.grass,
  'riesenwuchs' => Icons.height,
  'zeitraffer' => Icons.timer,
  'kuschelgen' => Icons.favorite,
  'zwillinge' => Icons.people,
  'herdentrieb' => Icons.door_front_door,
  'drillinge' => Icons.egg,
  'chimaere' => Icons.biotech,
  _ => Icons.science,
};

String _speciesEmoji(String id) => switch (id) {
  'huhn' => '🐔',
  'rind' => '🐂',
  'kobe' => '🐃',
  'wagyu' => '🐄',
  'goldwagyu' => '🏅',
  'mondkalb' => '🌙',
  _ => '🧬',
};

String _branchName(GeneBranch b) => switch (b) {
  GeneBranch.fleisch => GeneticsText.branchFleisch,
  GeneBranch.wachstum => GeneticsText.branchWachstum,
  GeneBranch.herde => GeneticsText.branchHerde,
};

/// Öffnet das Gen-Labor als Vollbild über dem Spiel.
Future<void> openGeneticsLab(BuildContext context, {required GameState game}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xAA000000),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      // Eigener Messenger, damit Hinweise nur im Labor erscheinen.
      pageBuilder: (_, _, _) =>
          ScaffoldMessenger(child: GeneticsLab(game: game)),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(
            begin: 0.96,
            end: 1.0,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ),
  );
}

/// Karte in der Farm-Upgrade-Leiste, die das Gen-Labor öffnet.
class GeneticsEntryCard extends StatelessWidget {
  const GeneticsEntryCard({
    super.key,
    required this.levels,
    required this.onOpen,
  });

  final Map<String, int> levels;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final unlocked = geneticsUnlocked(levels);
    final level = levels[GeneticsConfig.animalUpgradeId] ?? 0;
    return Material(
      key: const ValueKey('genetics-entry'),
      color: unlocked ? const Color(0xFF12302C) : const Color(0xFF1C2524),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: unlocked ? _Lab.accent : _Lab.line,
          width: unlocked ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    unlocked ? Icons.biotech : Icons.lock,
                    size: 20,
                    color: unlocked ? _Lab.accent : _Lab.muted,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      GeneticsText.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _Lab.text,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: _Lab.muted, size: 20),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                unlocked
                    ? GeneticsText.entryDescription
                    : GeneticsText.locked(level, GeneticsConfig.unlockLevel),
                style: TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: unlocked ? _Lab.muted : _Lab.warn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Das Gen-Labor: Tech-Tree mit Evolutionstraits und Kreuzung von
/// Tierarten. Käufe verändern direkt den Spielstand.
class GeneticsLab extends StatefulWidget {
  const GeneticsLab({super.key, required this.game});

  final GameState game;

  @override
  State<GeneticsLab> createState() => _GeneticsLabState();
}

class _GeneticsLabState extends State<GeneticsLab> {
  int _tab = 0;
  String? _selectedTrait;
  String? _parentA;
  String? _parentB;
  final List<String> _crossTraits = [];

  bool get _unlocked => geneticsUnlocked(widget.game.levels);

  @override
  void initState() {
    super.initState();
    final cross = widget.game.activeCross;
    if (cross != null) {
      _parentA = cross.parentA;
      _parentB = cross.parentB;
      _crossTraits.addAll(cross.traits);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 720;
          final margin = wide ? 28.0 : 8.0;
          return Padding(
            padding: EdgeInsets.all(margin),
            child: SafeArea(
              child: Container(
                key: const ValueKey('genetics-lab'),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_Lab.bg2, _Lab.bg],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _Lab.accentDim, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x6610E0B0), blurRadius: 30),
                  ],
                ),
                child: CustomPaint(
                  painter: const _GridPainter(),
                  child: Column(
                    children: [
                      _header(wide),
                      if (!_unlocked) _lockBanner(),
                      _tabs(),
                      Expanded(
                        child: _tab == 0 ? _treeTab(wide) : _crossTab(wide),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _header(bool wide) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
      child: Row(
        children: [
          const SizedBox(width: 40, height: 40, child: _HelixIcon()),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  GeneticsText.title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _Lab.accent,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  GeneticsText.subtitle,
                  style: TextStyle(fontSize: 12, color: _Lab.muted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x33000000),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _Lab.line),
            ),
            child: Text(
              formatEuro(widget.game.money),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _Lab.gold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('genetics-close'),
            tooltip: GeneticsText.close,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close, color: _Lab.text),
          ),
        ],
      ),
    );
  }

  Widget _lockBanner() {
    final level = widget.game.levels[GeneticsConfig.animalUpgradeId] ?? 0;
    return Container(
      key: const ValueKey('genetics-locked'),
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x33F0A23A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _Lab.warn),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, size: 18, color: _Lab.warn),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${GeneticsText.locked(level, GeneticsConfig.unlockLevel)} · '
              '${GeneticsText.preview}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _Lab.warn,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(int i, IconData icon, String label) {
      final active = _tab == i;
      return Expanded(
        child: GestureDetector(
          key: ValueKey('genetics-tab-$i'),
          onTap: () => setState(() => _tab = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? const Color(0x335FE3C0) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: active ? _Lab.accent : _Lab.line),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: active ? _Lab.accent : _Lab.muted),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: active ? _Lab.text : _Lab.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          tab(0, Icons.account_tree, GeneticsText.tabTree),
          const SizedBox(width: 8),
          tab(1, Icons.merge_type, GeneticsText.tabCross),
        ],
      ),
    );
  }

  // ---------- Tech-Tree ----------

  /// Alle Voraussetzungen von [id], rekursiv, inklusive [id].
  Set<String> _path(String id) {
    final out = <String>{};
    void walk(String t) {
      if (!out.add(t)) return;
      for (final r in geneTrait(t).requires) {
        walk(r);
      }
    }

    walk(id);
    return out;
  }

  Widget _treeTab(bool wide) {
    final tree = _TraitTree(
      selected: _selectedTrait,
      highlighted: _selectedTrait == null ? const {} : _path(_selectedTrait!),
      researched: widget.game.researchedTraits,
      onSelect: (id) => setState(() => _selectedTrait = id),
    );
    final detail = _traitDetail();
    if (wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: tree),
            const SizedBox(width: 14),
            SizedBox(width: 300, child: detail),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(
        children: [
          Expanded(child: tree),
          const SizedBox(height: 8),
          ConstrainedBox(
            // Ohne Auswahl nur eine schmale Hinweiszeile, mehr Platz für
            // den Baum.
            constraints: BoxConstraints(
              maxHeight: _selectedTrait == null ? 52 : 230,
            ),
            child: detail,
          ),
        ],
      ),
    );
  }

  Widget _traitDetail() {
    final id = _selectedTrait;
    final box = BoxDecoration(
      color: _Lab.panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _Lab.line),
    );
    if (id == null) {
      return Container(
        decoration: box,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: const Text(
          GeneticsText.pickTrait,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: _Lab.muted),
        ),
      );
    }
    final t = geneTrait(id);
    final capstone = t.tier == GeneticsConfig.traitCostPerTier.length;
    final color = capstone ? _Lab.gold : _Lab.accent;
    return Container(
      key: ValueKey('trait-detail-$id'),
      decoration: box,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_traitIcon(id), color: color, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _Lab.text,
                        ),
                      ),
                      Text(
                        '${_branchName(t.branch)} · ${GeneticsText.tier(t.tier)}',
                        style: const TextStyle(fontSize: 12, color: _Lab.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              t.description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: _Lab.text,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              GeneticsText.effect,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _Lab.muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              t.effect,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '${GeneticsText.requires}:',
                  style: TextStyle(fontSize: 12, color: _Lab.muted),
                ),
                if (t.requires.isEmpty)
                  const Text(
                    GeneticsText.noRequirement,
                    style: TextStyle(fontSize: 12, color: _Lab.text),
                  ),
                for (final r in t.requires)
                  _miniChip(
                    geneTrait(r).name,
                    _traitIcon(r),
                    onTap: () => setState(() => _selectedTrait = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('trait-buy'),
                onPressed: widget.game.canResearchTrait(id)
                    ? () => setState(() => widget.game.researchTrait(id))
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: capstone ? _Lab.gold : _Lab.accent,
                  foregroundColor: const Color(0xFF0C1719),
                  disabledBackgroundColor: const Color(0xFF26393A),
                  disabledForegroundColor: _Lab.lockedText,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: Icon(
                  widget.game.researchedTraits.contains(id)
                      ? Icons.check
                      : Icons.science,
                  size: 18,
                ),
                label: Text(
                  widget.game.researchedTraits.contains(id)
                      ? GeneticsText.researched
                      : GeneticsText.buy(t.cost),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String label, IconData icon, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0x225FE3C0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Lab.accentDim),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: _Lab.accent),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: _Lab.text)),
          ],
        ),
      ),
    );
  }

  // ---------- Kreuzen ----------

  Widget _crossTab(bool wide) {
    final a = _parentA == null
        ? null
        : geneSpecies.firstWhere((s) => s.id == _parentA);
    final b = _parentB == null
        ? null
        : geneSpecies.firstWhere((s) => s.id == _parentB);
    final parents = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _parentSlot(
            GeneticsText.parentA,
            _parentA,
            (id) => setState(() => _parentA = id),
            'a',
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 54, 8, 0),
          child: Icon(Icons.close, color: _Lab.accent, size: 28),
        ),
        Expanded(
          child: _parentSlot(
            GeneticsText.parentB,
            _parentB,
            (id) => setState(() => _parentB = id),
            'b',
          ),
        ),
      ],
    );
    final result = _crossResult(a, b);
    final traits = _crossTraitPicker();
    final children = wide
        ? [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: parents),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: result),
              ],
            ),
            const SizedBox(height: 14),
            traits,
          ]
        : [
            parents,
            const SizedBox(height: 10),
            result,
            const SizedBox(height: 10),
            traits,
          ];
    return SingleChildScrollView(
      key: const ValueKey('genetics-cross'),
      padding: EdgeInsets.fromLTRB(wide ? 16 : 10, 0, wide ? 16 : 10, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _parentSlot(
    String label,
    String? selected,
    ValueChanged<String> onPick,
    String key,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _Lab.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected != null ? _Lab.accent : _Lab.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _Lab.muted,
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x22000000),
                border: Border.all(
                  color: selected != null ? _Lab.accent : _Lab.line,
                  width: 2,
                ),
              ),
              child: selected == null
                  ? const Icon(Icons.help_outline, color: _Lab.muted, size: 28)
                  : Text(
                      _speciesEmoji(selected),
                      style: const TextStyle(fontSize: 32),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              for (final s in geneSpecies.take(
                widget.game.config.animalTier + 1,
              ))
                ChoiceChip(
                  key: ValueKey('species-$key-${s.id}'),
                  label: Text('${_speciesEmoji(s.id)} ${s.name}'),
                  selected: s.id == selected,
                  onSelected: (_) => onPick(s.id),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: s.id == selected
                        ? const Color(0xFF0C1719)
                        : _Lab.text,
                  ),
                  selectedColor: _Lab.accent,
                  backgroundColor: const Color(0xFF1A2E31),
                  side: const BorderSide(color: _Lab.line),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _crossResult(GeneSpecies? a, GeneSpecies? b) {
    final ready = a != null && b != null;
    final cost = GeneticsConfig.crossCost(_crossTraits.length);
    return Container(
      key: const ValueKey('cross-result'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: ready
            ? const LinearGradient(
                colors: [Color(0xFF173B36), Color(0xFF10201F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: ready ? null : _Lab.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ready ? _Lab.accent : _Lab.line),
      ),
      child: Column(
        children: [
          const Text(
            GeneticsText.result,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _Lab.muted,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 64,
            child: ready
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _speciesEmoji(a.id),
                        style: const TextStyle(fontSize: 34),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(Icons.add, color: _Lab.accent, size: 20),
                      ),
                      Text(
                        _speciesEmoji(b.id),
                        style: const TextStyle(fontSize: 34),
                      ),
                    ],
                  )
                : const Icon(Icons.biotech, color: _Lab.line, size: 48),
          ),
          Text(
            ready ? crossName(a, b) : GeneticsText.crossEmpty,
            key: const ValueKey('cross-name'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: ready ? 20 : 14,
              fontWeight: ready ? FontWeight.w800 : FontWeight.w400,
              color: ready ? _Lab.text : _Lab.muted,
            ),
          ),
          if (ready && _crossTraits.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (final id in _crossTraits)
                  _miniChip(geneTrait(id).name, _traitIcon(id)),
              ],
            ),
          ],
          if (widget.game.activeCross case final cross?) ...[
            const SizedBox(height: 8),
            Text(
              GeneticsText.activeCross(
                crossName(
                  geneSpecies.firstWhere((s) => s.id == cross.parentA),
                  geneSpecies.firstWhere((s) => s.id == cross.parentB),
                ),
              ),
              style: const TextStyle(color: _Lab.gold, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('cross-buy'),
              onPressed:
                  a != null &&
                      b != null &&
                      widget.game.canCrossGenes(a.id, b.id, _crossTraits)
                  ? () => setState(
                      () => widget.game.crossGenes(a.id, b.id, _crossTraits),
                    )
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: _Lab.accent,
                foregroundColor: const Color(0xFF0C1719),
                disabledBackgroundColor: const Color(0xFF26393A),
                disabledForegroundColor: _Lab.lockedText,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: Icon(_unlocked ? Icons.merge_type : Icons.lock, size: 18),
              label: Text(
                GeneticsText.cross(cost),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _crossTraitPicker() {
    const max = GeneticsConfig.crossTraitSlots;
    final full = _crossTraits.length >= max;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _Lab.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Lab.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            GeneticsText.traitSlots(_crossTraits.length, max),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _Lab.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.game.researchedTraits.isEmpty
                ? GeneticsText.researchFirst
                : GeneticsText.traitSlotsHint,
            style: const TextStyle(fontSize: 12, color: _Lab.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in geneTraits.where(
                (t) => widget.game.researchedTraits.contains(t.id),
              ))
                FilterChip(
                  key: ValueKey('cross-trait-${t.id}'),
                  avatar: Icon(
                    _traitIcon(t.id),
                    size: 16,
                    color: _crossTraits.contains(t.id)
                        ? const Color(0xFF0C1719)
                        : _Lab.accent,
                  ),
                  label: Text(t.name),
                  selected: _crossTraits.contains(t.id),
                  showCheckmark: false,
                  onSelected: !_crossTraits.contains(t.id) && full
                      ? null
                      : (on) => setState(() {
                          on
                              ? _crossTraits.add(t.id)
                              : _crossTraits.remove(t.id);
                        }),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: _crossTraits.contains(t.id)
                        ? const Color(0xFF0C1719)
                        : _Lab.text,
                  ),
                  selectedColor: _Lab.accent,
                  backgroundColor: const Color(0xFF1A2E31),
                  disabledColor: const Color(0xFF142224),
                  side: const BorderSide(color: _Lab.line),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Der Baum: drei Äste als Spalten, Stufen als Zeilen, Linien zwischen
/// Trait und Voraussetzung.
class _TraitTree extends StatelessWidget {
  const _TraitTree({
    required this.selected,
    required this.highlighted,
    required this.researched,
    required this.onSelect,
  });

  final String? selected;
  final Set<String> highlighted;
  final Set<String> researched;
  final ValueChanged<String> onSelect;

  static const _headerH = 30.0;
  static const _minRowH = 92.0;

  @override
  Widget build(BuildContext context) {
    final tiers = GeneticsConfig.traitCostPerTier.length;
    return LayoutBuilder(
      builder: (context, c) {
        final rowH = ((c.maxHeight - _headerH) / tiers).clamp(_minRowH, 140.0);
        final height = _headerH + rowH * tiers;
        final colW = c.maxWidth / GeneBranch.values.length;
        final node = (colW - 12).clamp(56.0, 84.0);
        Offset center(GeneTrait t) => Offset(
          colW * (t.branch.index + 0.5),
          _headerH + rowH * (t.tier - 0.5),
        );
        final tree = SizedBox(
          width: c.maxWidth,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TreeLinesPainter(
                    center: center,
                    highlighted: highlighted,
                    rowH: rowH,
                    colW: colW,
                    node: node,
                  ),
                ),
              ),
              for (final b in GeneBranch.values)
                Positioned(
                  left: colW * b.index,
                  width: colW,
                  top: 0,
                  height: _headerH,
                  child: Center(
                    child: Text(
                      _branchName(b).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: _Lab.muted,
                      ),
                    ),
                  ),
                ),
              for (final t in geneTraits)
                Positioned(
                  left: center(t).dx - node / 2,
                  top: center(t).dy - node / 2 - 8,
                  width: node,
                  child: _TraitNode(
                    trait: t,
                    size: node,
                    selected: t.id == selected,
                    highlighted: highlighted.contains(t.id),
                    researched: researched.contains(t.id),
                    onTap: () => onSelect(t.id),
                  ),
                ),
            ],
          ),
        );
        return SingleChildScrollView(
          key: const ValueKey('trait-tree'),
          child: tree,
        );
      },
    );
  }
}

class _TraitNode extends StatelessWidget {
  const _TraitNode({
    required this.trait,
    required this.size,
    required this.selected,
    required this.highlighted,
    required this.researched,
    required this.onTap,
  });

  final GeneTrait trait;
  final double size;
  final bool selected;
  final bool highlighted;
  final bool researched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final capstone = trait.tier == GeneticsConfig.traitCostPerTier.length;
    final root = trait.requires.isEmpty;
    final base = capstone ? _Lab.gold : _Lab.accent;
    final border = selected
        ? base
        : highlighted
        ? base.withValues(alpha: 0.7)
        : researched
        ? _Lab.gold
        : root
        ? _Lab.accentDim
        : _Lab.line;
    return Semantics(
      button: true,
      label: trait.name,
      child: GestureDetector(
        key: ValueKey('trait-${trait.id}'),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: size * 0.62,
              height: size * 0.62,
              decoration: BoxDecoration(
                shape: capstone ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: capstone ? null : BorderRadius.circular(12),
                color: selected
                    ? base.withValues(alpha: 0.25)
                    : const Color(0xFF13272A),
                border: Border.all(color: border, width: selected ? 3 : 2),
                boxShadow: selected || capstone
                    ? [
                        BoxShadow(
                          color: base.withValues(alpha: 0.5),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    _traitIcon(trait.id),
                    size: size * 0.32,
                    color: root || selected || highlighted || capstone
                        ? base
                        : _Lab.muted,
                  ),
                  if (!root && !researched)
                    const Positioned(
                      right: 3,
                      bottom: 3,
                      child: Icon(Icons.lock, size: 11, color: _Lab.lockedText),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              trait.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.15,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected || highlighted ? _Lab.text : _Lab.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TreeLinesPainter extends CustomPainter {
  _TreeLinesPainter({
    required this.center,
    required this.highlighted,
    required this.rowH,
    required this.colW,
    required this.node,
  });

  final Offset Function(GeneTrait) center;
  final double node;
  final Set<String> highlighted;
  final double rowH;
  final double colW;

  @override
  void paint(Canvas canvas, Size size) {
    // Zarte Stufenlinien im Hintergrund.
    final rule = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 1;
    for (var i = 1; i < GeneticsConfig.traitCostPerTier.length; i++) {
      final y = _TraitTree._headerH + rowH * i - 8;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), rule);
    }
    for (final t in geneTraits) {
      for (final r in t.requires) {
        // Von unter dem Namen der Voraussetzung zur Oberkante des Traits.
        final from = center(geneTrait(r)) + Offset(0, node * 0.12 + 26);
        final to = center(t) - Offset(0, node / 2 + 8);
        final on = highlighted.contains(t.id) && highlighted.contains(r);
        final paint = Paint()
          ..color = on ? _Lab.accent : _Lab.line
          ..strokeWidth = on ? 3 : 2
          ..style = PaintingStyle.stroke;
        final mid = (from.dy + to.dy) / 2;
        final path = Path()
          ..moveTo(from.dx, from.dy)
          ..cubicTo(from.dx, mid, to.dx, mid, to.dx, to.dy);
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TreeLinesPainter old) =>
      old.highlighted != highlighted || old.rowH != rowH || old.colW != colW;
}

/// Feines Laborraster im Hintergrund.
class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x0D5FE3C0)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

/// Kleine gezeichnete DNA-Helix fürs Logo.
class _HelixIcon extends StatelessWidget {
  const _HelixIcon();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _HelixPainter());
}

class _HelixPainter extends CustomPainter {
  const _HelixPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final a = Paint()
      ..color = _Lab.accent
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final b = Paint()
      ..color = _Lab.gold
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final rung = Paint()
      ..color = const Color(0x88E6F4F1)
      ..strokeWidth = 1.4;
    final p1 = Path(), p2 = Path();
    const steps = 24;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final y = size.height * t;
      final s = math.sin(t * 2 * math.pi);
      final x1 = size.width * (0.5 + 0.32 * s);
      final x2 = size.width * (0.5 - 0.32 * s);
      if (i == 0) {
        p1.moveTo(x1, y);
        p2.moveTo(x2, y);
      } else {
        p1.lineTo(x1, y);
        p2.lineTo(x2, y);
      }
      if (i % 4 == 2) canvas.drawLine(Offset(x1, y), Offset(x2, y), rung);
    }
    canvas.drawPath(p1, a);
    canvas.drawPath(p2, b);
  }

  @override
  bool shouldRepaint(_HelixPainter old) => false;
}
