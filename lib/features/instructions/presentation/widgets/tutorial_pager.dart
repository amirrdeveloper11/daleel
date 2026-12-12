import 'package:flutter/material.dart';

import '../../../../core/design/damascus_colors.dart';
import '../../../../core/design/damascus_panel.dart';
import '../../../../core/design/game_buttons.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../game/presentation/widgets/word_card.dart';
import '../../../guide/presentation/guide_emblem.dart';

/// Six-step interactive tutorial narrated by the built-in guide. The sample
/// cards are practice props only and are clearly labelled as such.
class TutorialPager extends StatefulWidget {
  const TutorialPager({super.key, required this.onFinish, this.onSkip});

  final VoidCallback onFinish;
  final VoidCallback? onSkip;

  @override
  State<TutorialPager> createState() => _TutorialPagerState();
}

class _TutorialPagerState extends State<TutorialPager> {
  static const _pages = 6;
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _pages - 1) {
      widget.onFinish();
    } else {
      _controller.nextPage(
        duration: DmSpace.medium,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = _index == _pages - 1;
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: widget.onSkip ?? widget.onFinish,
            child: Text(l10n.t('tut_skip')),
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: _pages,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _TutorialPage(step: i + 1),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _pages; i++)
              AnimatedContainer(
                duration: DmSpace.fast,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _index ? Dm.gold : Dm.gold.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: GoldButton(
            label: last ? l10n.t('tut_start') : l10n.t('tut_next'),
            icon: last ? Icons.play_arrow_rounded : Icons.arrow_forward_rounded,
            onPressed: _next,
          ),
        ),
      ],
    );
  }
}

class _TutorialPage extends StatelessWidget {
  const _TutorialPage({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(height: 230, child: Center(child: _illustration(context))),
          const SizedBox(height: 18),
          Text(
            l10n.t('tut_title_$step'),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Dm.gold),
          ),
          const SizedBox(height: 12),
          DamascusPanel(
            tint: Dm.deepTeal,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GuideEmblem(size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.t('tut_body_$step'),
                    style: const TextStyle(height: 1.45, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _illustration(BuildContext context) {
    final ar = AppLocalizations.of(context).isArabic;
    final words = ar
        ? const ['شمس', 'بحر', 'باب', 'نجمة', 'قلم', 'جبل']
        : const ['Sun', 'Sea', 'Door', 'Star', 'Pen', 'Hill'];
    switch (step) {
      case 1:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _teamBadge(Dm.teamRed, Icons.diamond_rounded),
            const SizedBox(width: 18),
            const Icon(Icons.bolt_rounded, color: Dm.gold, size: 36),
            const SizedBox(width: 18),
            _teamBadge(Dm.teamBlue, Icons.circle),
          ],
        );
      case 2:
        return _grid(
          words,
          const ['red', 'blue', 'neutral', 'assassin', 'red', 'blue'],
          true,
          false,
        );
      case 3:
        return _grid(
          words,
          const ['red', 'blue', 'neutral', 'assassin', 'red', 'blue'],
          false,
          true,
        );
      case 4:
        return _clueDemo(context, ar);
      case 5:
        return SizedBox(
          width: 120,
          height: 150,
          child: _PracticeCard(
            word: ar ? 'قاتل' : 'Assassin',
            color: 'assassin',
            spymaster: false,
          ),
        );
      default:
        return const _TimerDemo();
    }
  }

  Widget _teamBadge(Color color, IconData icon) => Container(
    width: 86,
    height: 86,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withValues(alpha: .6), Dm.midnight],
      ),
      border: Border.all(color: color, width: 2),
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: .4), blurRadius: 18),
      ],
    ),
    child: Icon(icon, color: Colors.white, size: 34),
  );

  Widget _grid(
    List<String> words,
    List<String> colors,
    bool spy,
    bool tappable,
  ) => SizedBox(
    width: 300,
    child: GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.35,
      children: [
        for (var i = 0; i < words.length; i++)
          _PracticeCard(
            word: words[i],
            color: colors[i],
            spymaster: spy,
            tappable: tappable,
          ),
      ],
    ),
  );

  Widget _clueDemo(BuildContext context, bool ar) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    decoration: BoxDecoration(
      color: Dm.teamRed.withValues(alpha: .2),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Dm.teamRed),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.lightbulb_rounded, color: Dm.gold),
        const SizedBox(width: 10),
        Text(
          ar ? 'ماء · 2' : 'Water · 2',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Dm.gold,
          ),
        ),
      ],
    ),
  );
}

/// A tappable practice card; flips locally and never touches game state.
class _PracticeCard extends StatefulWidget {
  const _PracticeCard({
    required this.word,
    required this.color,
    required this.spymaster,
    this.tappable = true,
  });

  final String word;
  final String color;
  final bool spymaster;
  final bool tappable;

  @override
  State<_PracticeCard> createState() => _PracticeCardState();
}

class _PracticeCardState extends State<_PracticeCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) => WordCard(
    word: widget.word,
    color: _revealed || widget.spymaster ? widget.color : null,
    revealed: _revealed,
    spymaster: widget.spymaster,
    onTap: widget.tappable && !widget.spymaster && !_revealed
        ? () => setState(() => _revealed = true)
        : null,
  );
}

class _TimerDemo extends StatelessWidget {
  const _TimerDemo();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 1, end: 0),
    duration: const Duration(seconds: 6),
    builder: (context, v, _) => Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 130,
          height: 130,
          child: CircularProgressIndicator(
            value: v,
            strokeWidth: 9,
            backgroundColor: Dm.gold.withValues(alpha: .15),
            color: v < .25 ? Dm.danger : Dm.gold,
          ),
        ),
        Icon(
          Icons.timer_rounded,
          size: 46,
          color: v < .25 ? Dm.danger : Dm.gold,
        ),
      ],
    ),
  );
}
