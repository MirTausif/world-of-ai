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
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.5,
                child: SingleChildScrollView(child: Column(children: [
                for (final l in mapLayers)
                  ChoiceChip(
                    label: Text(l, style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    selected: _layer == l,
                    onSelected: (_) => setState(() => _layer = l),
                  ),
              ])),
              ),
            ),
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
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _ink, width: 3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(c?.name ?? shape.name,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: _ink)),
            IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
          ]),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              c == null
                  ? 'No business data for this territory.'
                  : 'Tier ${c.tier}   People ${_short(c.population)}   '
                      'GDP per person \$${_short(c.gdpPerCapita)}   '
                      'Internet ${c.internetPercent.value?.round() ?? '?'}%',
              style: const TextStyle(color: _ink),
            ),
          ),
          if (c != null && !game.founded)
            FilledButton(
              onPressed: () => showFoundDialog(context, game, c),
              child: const Text('Found company here'),
            ),
          if (c != null && game.founded)
            FilledButton(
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
