import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import 'company_panels.dart';
import 'deals_panel.dart';
import 'models_panel.dart';
import 'panels.dart';
import 'rivals_panel.dart';
import 'risk_panel.dart';
import 'ui.dart';
import 'world_panel.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.game});
  final GameState game;

  Widget _meter(String label, int value, Color color) => SizedBox(
        width: 54,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: const TextStyle(fontSize: 8, color: ink)),
          LinearProgressIndicator(
              value: value / 100,
              minHeight: 4,
              color: color,
              backgroundColor: const Color(0xFFE6E8F0),
              borderRadius: BorderRadius.circular(4)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = game.today;
    const bold = TextStyle(fontWeight: FontWeight.bold, color: ink, fontSize: 12);
    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: card(),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(children: [
          Text(usd(game.money), style: bold),
          const SizedBox(width: 12),
          for (final s in const {0: 'II', 1: '1x', 2: '2x', 4: '4x'}.entries)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => game.setSpeed(s.key),
              child: Container(
                width: 32,
                height: 28,
                margin: const EdgeInsets.only(right: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: game.speed == s.key ? orange : null,
                  border: Border.all(color: ink.withAlpha(60)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(s.value, style: bold),
              ),
            ),
          const SizedBox(width: 10),
          Text('${d.day} ${_months[d.month - 1]} ${d.year}', style: bold),
          const SizedBox(width: 10),
          _meter('Safety', game.safety, const Color(0xFF3CC46B)),
          const SizedBox(width: 10),
          _meter('Public Trust', game.trust, const Color(0xFF3B9BE8)),
          const SizedBox(width: 10),
          _meter('World Danger', game.danger, const Color(0xFFE8504F)),
        ]),
      ),
    );
  }
}

/// Assistant, latest news line and the five menu buttons.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.game, required this.data});
  final GameState game;
  final GameData data;

  @override
  Widget build(BuildContext context) {
    final news = game.news(data);
    final line = !game.founded
        ? 'Welcome! Tap a country to found your company.'
        : game.bankrupt
            ? '${game.future.ending ?? 'Game over.'} Company > New game.'
            : game.risk.lawsuit
            ? 'Lawsuit! Open Risk to answer.'
            : game.money < 0
            ? 'No cash! Open Deals before it is too late.'
            : news.isEmpty
            ? 'No news yet.'
            : news.first.title;
    final menu = <String, Widget Function()>{
      'Company': () => companyPanel(game),
      'AI Lab': () => labPanel(game),
      'Servers': () => serversPanel(game),
      'Deals': () => dealsPanel(game, data),
      'Rivals': () => rivalsPanel(game, data),
      'Models': () => modelsPanel(game, data),
      'Risk': () => riskPanel(game),
      'World': () => worldPanel(game, data),
    };
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: () => showPanel(context, 'News', newsPanel(game, data)),
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 2, 10, 2),
            decoration: card(),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/assistant.png',
                  width: 26,
                  height: 26,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const CircleAvatar(
                      backgroundColor: pink, child: Text('A')),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ink, fontSize: 12)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            for (final item in menu.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: ink,
                    side: const BorderSide(color: ink, width: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 30),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () => showPanel(context, item.key, item.value()),
                  child: Text(item.key),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
