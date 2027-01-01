import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      home: StepOneScreen(),
    );
  }
}

// Step 1 setup test: same screen as the HTML version, now in Flutter.
// The tap count is saved on the phone and survives app restarts.
class StepOneScreen extends StatefulWidget {
  const StepOneScreen({super.key});

  @override
  State<StepOneScreen> createState() => _StepOneScreenState();
}

class _StepOneScreenState extends State<StepOneScreen> {
  static const _ink = Color(0xFF2D3142);
  int _taps = 0;

  @override
  void initState() {
    super.initState();
    _loadTaps();
  }

  Future<void> _loadTaps() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _taps = prefs.getInt('taps') ?? 0);
  }

  Future<void> _tap() async {
    setState(() => _taps++);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('taps', _taps);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF5EC8F2),
      body: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _ink, width: 3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'World Of Ai',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Step 1: setup test', style: TextStyle(color: _ink)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _tap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF9F43),
                  foregroundColor: _ink,
                  side: const BorderSide(color: _ink, width: 3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text(
                  'Tap',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  text: 'Saved taps: ',
                  style: const TextStyle(color: _ink),
                  children: [
                    TextSpan(
                      text: '$_taps',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
