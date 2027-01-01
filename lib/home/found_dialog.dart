import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';

Future<void> showFoundDialog(
    BuildContext context, GameState game, Country country) async {
  var name = '';
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text('New company in ${country.name}'),
      content: TextField(
        autofocus: true,
        maxLength: 30,
        decoration: const InputDecoration(labelText: 'Company name'),
        onChanged: (v) => name = v,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (name.trim().isEmpty) return;
            game.found(name, country);
            Navigator.pop(context);
          },
          child: const Text('Found company'),
        ),
      ],
    ),
  );
}
