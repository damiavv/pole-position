// Pole Position: F1 statistics and race prediction app.
// App shell: five tabs (Home, Races, Drivers & Teams, Predict, Fantasy), each with its
// own navigation stack so switching tabs does not lose your place.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/analytics/drivers_teams_screen.dart';
import 'screens/fantasy/fantasy_hub.dart';
import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/predictions/prediction_hub.dart';
import 'screens/races/races_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'state/app_state.dart';
import 'widgets/avatars.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fantasy Mode login (Firebase); the rest of the app works without it.
  final auth = await AuthService.create();
  await AvatarImages.load(); // optional driver photos / team logos (assets/README.md)
  // Appearance setting before the first frame, so a light-theme user never sees a dark flash.
  final prefs = await SharedPreferences.getInstance();
  final mode = AppState.themeModeFromName(prefs.getString('theme_mode'));
  AppColors.brightness = brightnessFor(mode);
  // The introduction shows once, on the first launch (DESIGN.md section 4).
  runApp(PolePositionApp(auth: auth, showIntro: prefs.getBool(AppState.introDonePref) != true));
}

/// Theme to use for an Appearance setting ("system" follows the phone's dark/light setting).
Brightness brightnessFor(ThemeMode mode) => switch (mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };

class PolePositionApp extends StatefulWidget {
  const PolePositionApp({super.key, this.api, this.auth, this.showIntro = false});
  final ApiClient? api; // injectable for tests
  final AuthService? auth; // null = login not set up
  final bool showIntro; // first launch (main() checks the saved setting; tests skip it unless they ask)
  @override
  State<PolePositionApp> createState() => _PolePositionAppState();
}

class _PolePositionAppState extends State<PolePositionApp> with WidgetsBindingObserver {
  late final AppState _state = AppState(widget.api ?? ApiClient(), auth: widget.auth, introOpen: widget.showIntro)..init();

  @override
  void initState() {
    super.initState();
    _state.addListener(_applyTheme);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _state.refreshIfOld(); // new results while the app was in the background
  }

  @override
  void didChangePlatformBrightness() => _applyTheme(); // phone switched dark/light ("Same as device")

  /// Switches the colour tokens when the Appearance setting (or the phone's theme) changes, then rebuilds
  /// every widget (also const ones, which read the tokens in build) without losing tab stacks or state.
  void _applyTheme() {
    final b = brightnessFor(_state.themeMode);
    if (b == AppColors.brightness || !mounted) return;
    setState(() => AppColors.brightness = b);
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state.removeListener(_applyTheme);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        state: _state,
        child: MaterialApp(
          title: 'Pole Position',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          // On wide screens (e.g. Chrome on a PC) keep a phone-like width.
          builder: (context, child) => ColoredBox(
            color: AppColors.background,
            child: Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: child),
            ),
          ),
          home: const AppShell(),
        ),
      );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _navigatorKeys = List.generate(5, (_) => GlobalKey<NavigatorState>());

  // Profile opens from the avatar button on Home (no Profile tab, DESIGN.md v2 section 3).
  static const _roots = <Widget>[HomeScreen(), RacesScreen(), DriversTeamsScreen(), PredictionHub(), FantasyHub()];

  void _onTab(int i) {
    if (i == _index) {
      // Tapping the current tab goes back to its first screen.
      _navigatorKeys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  void _onBack() {
    if (AppScope.of(context).introOpen) return; // the introduction has its own Back / Skip buttons
    final nav = _navigatorKeys[_index].currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
    } else if (_index != 0) {
      setState(() => _index = 0);
    } else {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.seasons.isEmpty) {
      // First load: show the logo while loading, or an error with retry.
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const PoleLogo(),
                const Gap(Space.xxl),
                if (s.loading)
                  const CircularProgressIndicator()
                else
                  ErrorView(message: '${s.error ?? 'No seasons found.'}', onRetry: s.init),
              ]),
            ),
          ),
        ),
      );
    }

    final shell = Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _roots.length; i++)
              Navigator(
                key: _navigatorKeys[i],
                onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _roots[i]),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _onTab,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.flag_rounded), label: 'Races'),
            NavigationDestination(icon: Icon(Icons.groups_rounded), label: 'Drivers'),
            NavigationDestination(icon: Icon(Icons.insights_rounded), label: 'Predict'),
            NavigationDestination(icon: Icon(Icons.stars_rounded), label: 'Fantasy'),
          ],
        ),
      );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      // The introduction covers the tabs, which stay underneath so nothing is lost when it is reopened.
      child: Stack(children: [shell, if (s.introOpen) const Positioned.fill(child: OnboardingScreen())]),
    );
  }
}
