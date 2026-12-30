import 'package:material_ui/material_ui.dart';
import 'screens/auth_screen.dart';
import 'screens/shell_screen.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SvrSmartFillApp());
}

class SvrSmartFillApp extends StatefulWidget {
  const SvrSmartFillApp({super.key});

  @override
  State<SvrSmartFillApp> createState() => _SvrSmartFillAppState();
}

class _SvrSmartFillAppState extends State<SvrSmartFillApp> {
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
          title: 'SVR SmartFill AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: !_state.ready
              ? const Scaffold(
                  backgroundColor: SvrColors.navy,
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvrLogo(size: 70),
                        SizedBox(height: 16),
                        Text(
                          'SVR SmartFill AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _state.isAuthenticated
                      ? ShellScreen(key: const ValueKey('shell'), state: _state)
                      : AuthScreen(key: const ValueKey('auth'), state: _state),
                ),
        );
      },
    );
  }
}
