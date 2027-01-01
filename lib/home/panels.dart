import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import 'ui.dart';

void showPanel(BuildContext context, String title, Widget body) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 520,
        decoration: card(),
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold, color: ink)),
            ),
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close)),
          ]),
          Flexible(child: body),
        ]),
      ),
    ),
  );
}

Widget message(String text) => Padding(
      padding: const EdgeInsets.all(12),
      child: Text(text, style: const TextStyle(color: ink)),
    );

Widget newsPanel(GameState game, GameData data) {
  final list = game.news(data);
  if (list.isEmpty) return message('No news yet.');
  return ListView.builder(
    shrinkWrap: true,
    itemCount: list.length,
    itemBuilder: (context, i) => ListTile(
      dense: true,
      title: Text(list[i].title),
      subtitle: list[i].detail.isEmpty ? null : Text(list[i].detail),
    ),
  );
}
