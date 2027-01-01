import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_data.dart';
import 'game_state.dart';

const _key = 'save';

/// Moves game days in real time and saves the game.
class Clock with WidgetsBindingObserver {
  Clock(this.game);
  final GameState game;
  Timer? _timer;
  SharedPreferences? _prefs;
  int _ms = 0;

  Future<void> start(GameData data) async {
    _prefs = await SharedPreferences.getInstance();
    game.economy = data.economy;
    game.countries = data.countries;
    game.expansion.infra = data.infra;
    final text = _prefs!.getString(_key);
    if (text != null) game.load(jsonDecode(text), data.countries);
    game.addListener(_save);
    WidgetsBinding.instance.addObserver(this);
    // One day is 1.25 s at 1x, 0.625 s at 2x, 0.3125 s at 4x.
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _ms += 250 * game.speed;
      if (_ms >= 1250) {
        _ms -= 1250;
        game.tick(data);
      }
    });
  }

  void _save() => _prefs?.setString(_key, jsonEncode(game.toJson()));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only a real backgrounding pauses; 'inactive' (notification shade,
    // system dialogs) must not stop the clock.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      game.setSpeed(0);
    }
  }

  void dispose() {
    _timer?.cancel();
    game.removeListener(_save);
    WidgetsBinding.instance.removeObserver(this);
  }
}
