// Pole Position: F1 statistics and race prediction app.
// App shell: four tabs (Home, Analytics, Predictions, Profile), each with its
// own navigation stack so switching tabs does not lose your place.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/analytics/analytics_hub.dart';
import 'screens/home/home_screen.dart';
import 'screens/predictions/prediction_hub.dart';
import 'screens/profile/profile_screen.dart';
import 'services/api_client.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

void main() => runApp(const PolePositionApp());

class PolePositionApp extends StatefulWidget {
  const PolePositionApp({super.key, this.api});
  final ApiClient? api; // injectable for tests
  @override
  State<PolePositionApp> createState() => _PolePositionAppState();
}

class _PolePositionAppState extends State<PolePositionApp> {
  late final AppState _state = AppState(widget.api ?? ApiClient())..init();

  @override
  void dispose() {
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
            color: AppColors.maroonDeep,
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
  final _navigatorKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());

  static const _roots = <Widget>[HomeScreen(), AnalyticsHub(), PredictionHub(), ProfileScreen()];

  void _onTab(int i) {
    if (i == _index) {
      // Tapping the current tab goes back to its first screen.
      _navigatorKeys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  void _onBack() {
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < 4; i++)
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
            NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Analytics'),
            NavigationDestination(icon: Icon(Icons.sports_score_rounded), label: 'Predictions'),
            NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
