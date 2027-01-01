import 'dart:async';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import 'ui.dart';

const _looks = <String, (IconData, Color)>{
  'war': (Icons.local_fire_department, Colors.red),
  'coup': (Icons.gavel, Colors.deepOrange),
  'disaster': (Icons.thunderstorm, Colors.indigo),
  'protest': (Icons.campaign, Colors.orange),
  'election': (Icons.how_to_vote, Colors.blue),
  'treaty': (Icons.handshake, Colors.green),
  'sanctions': (Icons.block, Colors.red),
  'export_control': (Icons.memory, Colors.purple),
  'cyber_incident': (Icons.bug_report, Colors.teal),
  'economic_crisis': (Icons.trending_down, Colors.red),
  'layoffs': (Icons.person_off, Colors.brown),
  'energy_supply_disruption': (Icons.bolt, Colors.amber),
  'model': (Icons.rocket_launch, Colors.purple),
  'future': (Icons.auto_awesome, Colors.pink),
};

/// A short animated card when something important happens today.
class EventFlash extends StatefulWidget {
  const EventFlash({super.key, required this.game, required this.data});
  final GameState game;
  final GameData data;

  @override
  State<EventFlash> createState() => _EventFlashState();
}

class _EventFlashState extends State<EventFlash> {
  ({String kind, String title})? _shown;
  DateTime? _day;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _day = widget.game.today;
    widget.game.addListener(_check);
  }

  void _check() {
    final day = widget.game.today;
    if (day == _day) return;
    _day = day;
    final found = [
      for (final n in widget.game.future.news)
        if (n.date == day) (kind: 'future', title: n.title),
      for (final e in widget.data.eventsOn(day))
        if (e.severity != 'minor') (kind: e.category, title: e.title),
      for (final m in widget.data.releasesOn(day))
        (kind: 'model', title: '${m.company} released ${m.name}'),
    ];
    if (found.isEmpty) return;
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _shown = null);
    });
    setState(() => _shown = found.first);
  }

  @override
  void dispose() {
    _hide?.cancel();
    widget.game.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _shown;
    if (s == null) return const SizedBox.shrink();
    final (icon, color) = _looks[s.kind] ?? (Icons.public, Colors.blueGrey);
    final shake = const {'war', 'coup', 'disaster', 'sanctions'}.contains(s.kind);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(s.title),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        builder: (_, t, child) => Transform.translate(
          // Bad news shakes, other news drops in.
          offset: shake
              ? Offset(12 * (1 - t) * ((t * 10).floor().isEven ? 1 : -1), 0)
              : Offset(0, -30 * (1 - t)),
          child: Transform.scale(
              scale: 0.6 + 0.4 * Curves.easeOutBack.transform(t),
              child: child),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(8),
          decoration: card(),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(width: 8),
            Flexible(
              child: Text(s.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: ink,
                      fontSize: 12,
                      decoration: TextDecoration.none)),
            ),
          ]),
        ),
      ),
    );
  }
}
