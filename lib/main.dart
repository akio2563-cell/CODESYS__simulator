import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/simulation_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const CodSysLearningApp());
}

class CodSysLearningApp extends StatelessWidget {
  const CodSysLearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SimulationProvider(),
      child: MaterialApp(
        title: 'CODESYS Motion Lab',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blueAccent,
            brightness: Brightness.dark,
            surface: const Color(0xFF0F0F1A),
          ),
          scaffoldBackgroundColor: const Color(0xFF0F0F1A),
          navigationRailTheme: const NavigationRailThemeData(
            backgroundColor: Color(0xFF16162A),
            selectedIconTheme: IconThemeData(color: Colors.blueAccent, size: 22),
            unselectedIconTheme: IconThemeData(color: Colors.white38, size: 20),
            selectedLabelTextStyle: TextStyle(color: Colors.blueAccent, fontSize: 11),
            unselectedLabelTextStyle: TextStyle(color: Colors.white38, fontSize: 11),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: Colors.white.withOpacity(0.07),
            labelStyle: const TextStyle(fontSize: 11, color: Colors.white70),
            side: const BorderSide(color: Colors.white24),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
