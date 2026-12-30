import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'state/app_state.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlindNavApp());
}

class BlindNavApp extends StatefulWidget {
  const BlindNavApp({super.key});

  @override
  State<BlindNavApp> createState() => _BlindNavAppState();
}

class _BlindNavAppState extends State<BlindNavApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'BlindNav',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _state.isDark ? ThemeMode.dark : ThemeMode.light,
          home: _state.booting
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : (_state.user == null
                  ? LoginScreen(state: _state)
                  : HomeShell(state: _state)),
        );
      },
    );
  }
}
