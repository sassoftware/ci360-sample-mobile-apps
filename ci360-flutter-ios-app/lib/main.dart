import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'shell.dart';
import 'theme.dart';

void main() {
  runApp(const Ci360SimpleApp());
}

class Ci360SimpleApp extends StatefulWidget {
  const Ci360SimpleApp({super.key});
  @override
  State<Ci360SimpleApp> createState() => _Ci360SimpleAppState();
}

class _Ci360SimpleAppState extends State<Ci360SimpleApp> {
  final AppState _state = AppState();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _state.init().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    }
    return ChangeNotifierProvider<AppState>.value(
      value: _state,
      child: MaterialApp(
        title: 'CI 360 Sample Mobile App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Ci360Colors.primary), useMaterial3: true),
        home: const RootView(),
      ),
    );
  }
}
