import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/hystory_screen.dart';
import 'screens/monthly_screens.dart';
import 'screens/settings_screen.dart';
import 'services/background_service.dart';
import 'widgets/app_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  BackgroundService.instance.loadBackground();
  runApp(const WorkTimeApp());
}

class WorkTimeApp extends StatelessWidget {
  const WorkTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: BackgroundService.instance,
      builder: (context, _) {
        final dynamicColor = BackgroundService.instance.dominantColor;

        return MaterialApp(
          title: 'WorkTime',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            // Il colore dell'app (icone, slider, testi in grassetto) prende il colore dinamico
            colorScheme: ColorScheme.fromSeed(seedColor: dynamicColor),
            scaffoldBackgroundColor: appBackground,
            useMaterial3: true,
          ),
          home: const MainNavigation(),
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

  final List<Widget> _screens = [
    const HomeScreen(),
    const HistoryScreen(),
    const MonthlyScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: BackgroundService.instance,
      builder: (context, _) {
        final bgImage = BackgroundService.instance.imageBytes;
        final dynamicColor = BackgroundService.instance.dominantColor;

        return Scaffold(
          // Sfondo classico con velo bianco (esattamente come prima)
          body: Container(
            decoration: BoxDecoration(
              color: appBackground,
              image: bgImage != null
                  ? DecorationImage(
                      image: MemoryImage(bgImage),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Colors.white.withAlpha(200),
                        BlendMode.dstATop,
                      ),
                    )
                  : null,
            ),
            child: _screens[_currentIndex],
          ),
          
          // La barra in basso si prende il colore dinamico!
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            backgroundColor: dynamicColor, // Colore dinamico qui
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white70,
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