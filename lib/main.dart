
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/hystory_screen.dart';
import 'screens/monthly_screens.dart';
import 'screens/settings_screen.dart';

import 'services/background_service.dart';
import 'services/theme_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ThemeService.instance.loadTheme();

  BackgroundService.instance.loadBackground();

  runApp(const WorkTimeApp());
}

class WorkTimeApp extends StatelessWidget {
  const WorkTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        return AnimatedBuilder(
          animation: BackgroundService.instance,
          builder: (context, _) {
            final dynamicColor =
                BackgroundService.instance.dominantColor;

            return MaterialApp(
              title: 'WorkTime',
              debugShowCheckedModeBanner: false,

              theme: ThemeService.lightTheme(dynamicColor),
              darkTheme: ThemeService.darkTheme(dynamicColor),
              themeMode: ThemeService.instance.themeMode,

              home: const MainNavigation(),
            );
          },
        );
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  // Permette di cambiare sezione anche dalla chat.
  void _selectTab(int index) {
    if (index < 0 || index >= 4) return;

    setState(() {
      _currentIndex = index;
    });
  }

  late final List<Widget> _screens = [
    HomeScreen(onNavigateToTab: _selectTab),
    const HistoryScreen(),
    const MonthlyScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: BackgroundService.instance,
      builder: (context, _) {
        final bgImage = BackgroundService.instance.imageBytes;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              image: bgImage != null
                  ? DecorationImage(
                      image: MemoryImage(bgImage),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        isDark
                            ? Colors.black.withAlpha(100)
                            : Colors.white.withAlpha(200),
                        BlendMode.dstATop,
                      ),
                    )
                  : null,
            ),
            child: _screens[_currentIndex],
          ),

          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _selectTab,
            backgroundColor: theme.colorScheme.surface,
            selectedItemColor: theme.colorScheme.primary,
            unselectedItemColor:
                theme.colorScheme.onSurfaceVariant,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: 'Storico',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.bar_chart),
                label: 'Mensile',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_outlined),
                activeIcon: Icon(Icons.settings),
                label: 'Impostazioni',
              ),
            ],
          ),
        );
      },
    );
  }
}
