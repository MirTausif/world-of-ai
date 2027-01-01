import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import 'company_panels.dart';
import 'deals_panel.dart';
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
        width: 70,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: const TextStyle(fontSize: 10, color: ink)),
          LinearProgressIndicator(
              value: value / 100,
              minHeight: 7,
              color: color,
              backgroundColor: const Color(0xFFE6E8F0),
              borderRadius: BorderRadius.circular(4)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = game.today;
    const bold = TextStyle(fontWeight: FontWeight.bold, color: ink);
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: card(),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(children: [
          Text(usd(game.money), style: bold),
          const SizedBox(width: 12),
          for (final s in const {0: 'II', 1: '1x', 2: '2x', 4: '4x'}.entries)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ChoiceChip(
                label: Text(s.value),
                showCheckmark: false,
                selectedColor: orange,
                selected: game.speed == s.key,
                onSelected: (_) => game.setSpeed(s.key),
              ),
            ),
          const SizedBox(width: 20),
          Text('${d.day} ${_months[d.month - 1]} ${d.year}', style: bold),
          const SizedBox(width: 20),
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
            ? 'Game over. Open Company, then New game.'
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
      'Risk': () => riskPanel(game),
      'World': () => worldPanel(game, data),
    };
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: () => showPanel(context, 'News', newsPanel(game, data)),
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
            decoration: card(),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/assistant.png',
                  width: 40,
                  height: 40,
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
                    style: const TextStyle(color: ink)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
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
                    side: const BorderSide(color: ink, width: 3),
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
