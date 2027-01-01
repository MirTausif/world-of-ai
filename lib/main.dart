import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'map/map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const WorldOfAiApp());
}

class WorldOfAiApp extends StatelessWidget {
  const WorldOfAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'World Of Ai',
      home: MapScreen(),
    );
  }
}
