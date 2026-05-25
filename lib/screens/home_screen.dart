import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/simulation_provider.dart';
import 'fb_lab_screen.dart';
import 'cam_demo_screen.dart';
import 'sync_demo_screen.dart';
import 'st_reference_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<({IconData icon, String label, String description, Widget screen})>
      _navItems = [
    (
      icon: Icons.science,
      label: 'FB Lab',
      description: 'MC_Move系FBを\nインタラクティブに実験',
      screen: const FbLabScreen(),
    ),
    (
      icon: Icons.rotate_right,
      label: 'Cam Demo',
      description: '電子カム曲線と\nMC_CamIn同期',
      screen: const CamDemoScreen(),
    ),
    (
      icon: Icons.sync,
      label: 'Sync Demo',
      description: 'マスター/スレーブ\nGearIn・CamIn',
      screen: const SyncDemoScreen(),
    ),
    (
      icon: Icons.code,
      label: 'ST Reference',
      description: 'ST言語コード例\n構文・パターン集',
      screen: const StReferenceScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Row(
        children: [
          // ── Navigation Rail ──
          NavigationRail(
            backgroundColor: const Color(0xFF16162A),
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            labelType: NavigationRailLabelType.all,
            minWidth: 80,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  const Icon(Icons.precision_manufacturing,
                      color: Colors.blueAccent, size: 28),
                  const SizedBox(height: 4),
                  const Text('CODESYS',
                      style: TextStyle(
                          color: Colors.blueAccent,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1)),
                  const Text('MOTION LAB',
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 8,
                          letterSpacing: 0.5)),
                  const SizedBox(height: 12),
                  // PLC cycle indicator
                  _CycleIndicator(simTime: sim.runtime.simTime),
                ],
              ),
            ),
            destinations: _navItems
                .map((item) => NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon:
                          Icon(item.icon, color: Colors.blueAccent),
                      label: Text(item.label,
                          style: const TextStyle(fontSize: 11)),
                    ))
                .toList(),
          ),
          const VerticalDivider(width: 1, color: Colors.white10),
          // ── Main content ──
          Expanded(
            child: Column(
              children: [
                // Header bar
                Container(
                  color: const Color(0xFF16162A),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  child: Row(
                    children: [
                      Text(
                        _navItems[_selectedIndex].label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _navItems[_selectedIndex]
                            .description
                            .replaceAll('\n', ' '),
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 12),
                      ),
                      const Spacer(),
                      // Sim time display
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          'T: ${sim.runtime.simTime.toStringAsFixed(2)} s  '
                          '| Cycle: 10 ms',
                          style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                              fontFamily: 'monospace'),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                // Screen content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _navItems[_selectedIndex].screen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Animated PLC cycle indicator
class _CycleIndicator extends StatelessWidget {
  final double simTime;
  const _CycleIndicator({required this.simTime});

  @override
  Widget build(BuildContext context) {
    // Blink based on sim time
    final phase = (simTime * 5).floor() % 2 == 0;
    return Column(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: phase ? Colors.greenAccent : Colors.green.withOpacity(0.3),
          ),
        ),
        const SizedBox(height: 2),
        const Text('RUN',
            style: TextStyle(
                color: Colors.green,
                fontSize: 7,
                letterSpacing: 0.5,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}
