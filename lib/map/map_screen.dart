import '../home/event_flash.dart';
import 'layers.dart';
import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/clock.dart';
import '../game/game_state.dart';
import '../home/expansion_panel.dart';
import '../home/found_dialog.dart';
import '../home/panels.dart';
import '../home/hud.dart';
import 'world_map.dart';

const _ink = Color(0xFF2D3142);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final Future<(GameData, List<CountryShape>)> _load = _loadAll();
  CountryShape? _selected;
  final _game = GameState();

  @override
  void dispose() {
    _clock.dispose();
    _game.dispose();
    super.dispose();
  }

  late final _clock = Clock(_game);
  String _layer = 'Map';

  Future<(GameData, List<CountryShape>)> _loadAll() async {
    final data = await GameData.load();
    final shapes = await CountryShape.load();
    await _clock.start(data);
    return (data, shapes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF5EC8F2),
      body: FutureBuilder(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Data error: ${snapshot.error}'));
          }
          final loaded = snapshot.data;
          if (loaded == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final (data, shapes) = loaded;
          return ListenableBuilder(
            listenable: _game,
            builder: (context, _) => Stack(children: [
            WorldMap(
              shapes: shapes,
              selectedId: _selected?.id,
              colors: layerColors(
                  _layer, data, _game.today, _game.headquarters?.name),
              onTap: (s) => setState(() => _selected = s),
            ),
            Align(
                alignment: Alignment.topCenter, child: TopBar(game: _game)),
            Align(
              alignment: Alignment.centerLeft,
              child: PopupMenuButton<String>(
                initialValue: _layer,
                onSelected: (l) => setState(() => _layer = l),
                itemBuilder: (_) => [
                  for (final l in mapLayers)
                    PopupMenuItem(value: l, height: 32, child: Text(l)),
                ],
                child: Container(
                  margin: const EdgeInsets.all(6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: _ink, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.layers, size: 16, color: _ink),
                    const SizedBox(width: 4),
                    Text(_layer,
                        style: const TextStyle(fontSize: 11, color: _ink)),
                  ]),
                ),
              ),
            ),
            Align(
                alignment: const Alignment(0, -0.35),
                child: EventFlash(game: _game, data: data)),
            if (_selected == null)
              Align(
                alignment: Alignment.bottomCenter,
                child: BottomBar(game: _game, data: data),
              )
            else
              Align(
                alignment: Alignment.bottomCenter,
                child: _CountryCard(
                  shape: _selected!,
                  country: data.countries
                      .where((c) => c.iso3 == _selected!.id)
                      .firstOrNull,
                  onClose: () => setState(() => _selected = null),
                  game: _game,
                ),
              ),
          ]),
          );
        },
      ),
    );
  }
}

class _CountryCard extends StatelessWidget {
  const _CountryCard({
    required this.shape,
    required this.country,
    required this.onClose,
    required this.game,
  });
  final CountryShape shape;
  final Country? country;
  final VoidCallback onClose;
  final GameState game;

  static String _short(Fact f) {
    final v = f.value;
    if (v == null) return 'Unknown';
    if (v >= 1e9) return '${(v / 1e9).toStringAsFixed(2)}B';
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(1)}M';
    if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final c = country;
    final small = FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        minimumSize: const Size(0, 30),
        textStyle: const TextStyle(fontSize: 12));
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 6),
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _ink, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(c?.name ?? shape.name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _ink)),
            ),
            const SizedBox(width: 8),
            IconButton(
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                iconSize: 18,
                icon: const Icon(Icons.close)),
          ]),
          Text(
            c == null
                ? 'No business data for this territory.'
                : 'Tier ${c.tier} · People ${_short(c.population)} · '
                    'GDP/person \$${_short(c.gdpPerCapita)} · '
                    'Internet ${c.internetPercent.value?.round() ?? '?'}%',
            style: const TextStyle(color: _ink, fontSize: 11),
          ),
          if (c != null && !game.founded)
            FilledButton(
              style: small,
              onPressed: () => showFoundDialog(context, game, c),
              child: const Text('Found company here'),
            ),
          if (c != null && game.founded)
            FilledButton(
              style: small,
              onPressed: () =>
                  showPanel(context, c.name, expansionPanel(game, c)),
              child: const Text('Expand here'),
            ),
          if (c != null && game.headquarters?.iso3 == c.iso3)
            Text('Headquarters of ${game.companyName}',
                style: const TextStyle(
                    color: _ink, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
