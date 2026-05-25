import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/simulation_provider.dart';
import '../widgets/waveform_chart.dart';
import '../widgets/axis_status_panel.dart';
import '../widgets/st_code_view.dart';
import '../models/fbs/mc_gear_in.dart';

class SyncDemoScreen extends StatefulWidget {
  const SyncDemoScreen({super.key});

  @override
  State<SyncDemoScreen> createState() => _SyncDemoScreenState();
}

class _SyncDemoScreenState extends State<SyncDemoScreen> {
  final _masterVelCtrl = TextEditingController(text: '100.0');
  int _gearNum = 1;
  int _gearDen = 1;
  bool _useGear = true; // true=GearIn, false=CamIn

  static const _gearPresets = [
    (num: 1, den: 1, label: '1:1 等速'),
    (num: 2, den: 1, label: '2:1 増速'),
    (num: 1, den: 2, label: '1:2 減速'),
    (num: -1, den: 1, label: '-1:1 逆転'),
  ];

  @override
  void dispose() {
    _masterVelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();

    return Row(
      children: [
        // ── Left: controls ──
        SizedBox(
          width: 300,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AxisStatusPanel(axis: sim.masterAxis, title: 'Master Axis'),
                const SizedBox(height: 8),
                AxisStatusPanel(axis: sim.slaveAxis, title: 'Slave Axis'),
                const SizedBox(height: 12),

                // Power
                _header('Axis Power'),
                Row(children: [
                  Expanded(child: _powerBtn('Master', sim.masterAxis.isPowered,
                      () => sim.setMasterPower(!sim.masterAxis.isPowered))),
                  const SizedBox(width: 6),
                  Expanded(child: _powerBtn('Slave', sim.slaveAxis.isPowered,
                      () => sim.setSlavePower(!sim.slaveAxis.isPowered))),
                ]),
                const SizedBox(height: 12),

                // Master velocity
                _header('Master Speed [mm/s]'),
                TextField(
                  controller: _masterVelCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    filled: true, fillColor: const Color(0xFF2A2A3E),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.all(10),
                    suffixText: 'mm/s',
                    suffixStyle: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: ElevatedButton.icon(
                    onPressed: sim.masterAxis.isPowered
                        ? () => sim.startMaster(
                              velocity: double.tryParse(_masterVelCtrl.text) ?? 100)
                        : null,
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Start Master'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.withOpacity(0.25),
                      foregroundColor: Colors.blueAccent,
                    ),
                  )),
                  const SizedBox(width: 6),
                  Expanded(child: OutlinedButton.icon(
                    onPressed: sim.stopMaster,
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text('Stop'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white54,
                      side: const BorderSide(color: Colors.white24),
                    ),
                  )),
                ]),
                const SizedBox(height: 16),

                // Sync mode selection
                _header('Sync Mode'),
                Row(children: [
                  Expanded(child: ChoiceChip(
                    label: const Text('MC_GearIn'),
                    selected: _useGear,
                    onSelected: (_) => setState(() => _useGear = true),
                    selectedColor: Colors.cyan.withOpacity(0.3),
                    labelStyle: TextStyle(
                        color: _useGear ? Colors.cyanAccent : Colors.white38,
                        fontSize: 11),
                  )),
                  const SizedBox(width: 6),
                  Expanded(child: ChoiceChip(
                    label: const Text('MC_CamIn'),
                    selected: !_useGear,
                    onSelected: (_) => setState(() => _useGear = false),
                    selectedColor: Colors.orange.withOpacity(0.3),
                    labelStyle: TextStyle(
                        color: !_useGear ? Colors.orangeAccent : Colors.white38,
                        fontSize: 11),
                  )),
                ]),
                const SizedBox(height: 12),

                // GearIn ratio presets
                if (_useGear) ...[
                  _header('Gear Ratio Presets'),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _gearPresets.map((p) {
                      final sel = _gearNum == p.num && _gearDen == p.den;
                      return ChoiceChip(
                        label: Text(p.label),
                        selected: sel,
                        onSelected: (_) =>
                            setState(() { _gearNum = p.num; _gearDen = p.den; }),
                        selectedColor: Colors.cyan.withOpacity(0.3),
                        labelStyle: TextStyle(
                            color: sel ? Colors.cyanAccent : Colors.white54,
                            fontSize: 11),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],

                // Start/Stop sync
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (sim.masterAxis.isPowered && sim.slaveAxis.isPowered)
                        ? () {
                            if (_useGear) {
                              sim.startGearIn(num: _gearNum, den: _gearDen);
                            } else {
                              sim.startCamIn();
                            }
                          }
                        : null,
                    icon: const Icon(Icons.sync, size: 16),
                    label: Text(_useGear ? 'Execute MC_GearIn' : 'Execute MC_CamIn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _useGear
                          ? Colors.cyan.withOpacity(0.25)
                          : Colors.orange.withOpacity(0.25),
                      foregroundColor:
                          _useGear ? Colors.cyanAccent : Colors.orangeAccent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: sim.stopSync,
                    icon: const Icon(Icons.sync_disabled, size: 16),
                    label: const Text('Stop Sync'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Sync status
                _header('FB Status'),
                if (_useGear) ...[
                  _statusRow('InGear', sim.fbGearIn.inGear, Colors.cyanAccent),
                  _statusRow('Busy',   sim.fbGearIn.busy,   Colors.white54),
                  _statusRow('Active', sim.fbGearIn.active, Colors.white54),
                ] else ...[
                  _statusRow('InSync', sim.fbCamIn.inSync,   Colors.orangeAccent),
                  _statusRow('Busy',   sim.fbCamIn.busy,     Colors.white54),
                  _statusRow('Active', sim.fbCamIn.active,   Colors.white54),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: sim.clearWaveform,
                  icon: const Icon(Icons.clear, size: 14),
                  label: const Text('Clear Waveform'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white38,
                    side: const BorderSide(color: Colors.white24),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 12),

        // ── Right: waveforms + phase plot ──
        Expanded(
          child: Column(
            children: [
              // Position comparison chart (both axes overlay)
              Expanded(
                flex: 2,
                child: _PositionOverlayChart(
                  masterWaveform: sim.masterAxis.waveform,
                  slaveWaveform: sim.slaveAxis.waveform,
                ),
              ),
              const SizedBox(height: 8),
              // Individual waveforms
              Expanded(
                child: Row(children: [
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Master',
                          style: TextStyle(color: Colors.blueAccent, fontSize: 11)),
                      Expanded(
                          child: WaveformChart(waveform: sim.masterAxis.waveform)),
                    ],
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_useGear ? 'Slave (Gear)' : 'Slave (Cam)',
                          style: TextStyle(
                              color: _useGear
                                  ? Colors.cyanAccent
                                  : Colors.orangeAccent,
                              fontSize: 11)),
                      Expanded(
                          child: WaveformChart(waveform: sim.slaveAxis.waveform)),
                    ],
                  )),
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 4),
    child: Text(label,
        style: const TextStyle(
            color: Colors.white38,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.bold)),
  );

  Widget _powerBtn(String label, bool active, VoidCallback onTap) =>
      ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: active
              ? Colors.green.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          foregroundColor: active ? Colors.greenAccent : Colors.white54,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Text('$label ${active ? "ON" : "OFF"}',
            style: const TextStyle(fontSize: 11)),
      );

  Widget _statusRow(String label, bool value, Color onColor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(children: [
      Container(
        width: 8, height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: value ? onColor : Colors.white24,
        ),
      ),
      const SizedBox(width: 8),
      Text(label,
          style: TextStyle(
              color: value ? onColor : Colors.white38, fontSize: 12)),
    ]),
  );
}

// Overlay chart showing both master and slave position
class _PositionOverlayChart extends StatelessWidget {
  final List waveform;
  final List masterWaveform;
  final List slaveWaveform;

  const _PositionOverlayChart({
    List? waveform,
    required List masterWaveform,
    required List slaveWaveform,
  })  : this.waveform = waveform ?? const [],
        this.masterWaveform = masterWaveform,
        this.slaveWaveform = slaveWaveform;

  @override
  Widget build(BuildContext context) {
    if (masterWaveform.isEmpty && slaveWaveform.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: const Center(
          child: Text('Start master axis to see waveforms',
              style: TextStyle(color: Colors.white38)),
        ),
      );
    }

    const windowSec = 10.0;
    final all = [...masterWaveform, ...slaveWaveform];
    if (all.isEmpty) return const SizedBox.shrink();

    final maxT = (all.last as dynamic).time as double;
    final minT = (maxT - windowSec).clamp(0.0, double.infinity);

    List<FlSpot> masterSpots = masterWaveform
        .where((p) => (p as dynamic).time >= minT)
        .map((p) => FlSpot((p as dynamic).time as double, (p as dynamic).position as double))
        .toList();
    List<FlSpot> slaveSpots = slaveWaveform
        .where((p) => (p as dynamic).time >= minT)
        .map((p) => FlSpot((p as dynamic).time as double, (p as dynamic).position as double))
        .toList();

    final allPos = [
      ...masterSpots.map((s) => s.y),
      ...slaveSpots.map((s) => s.y),
    ];
    if (allPos.isEmpty) return const SizedBox.shrink();

    double minY = allPos.reduce((a, b) => a < b ? a : b) - 10;
    double maxY = allPos.reduce((a, b) => a > b ? a : b) + 10;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('Position Overlay',
                style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            const SizedBox(width: 16),
            _legend(Colors.blueAccent, 'Master'),
            const SizedBox(width: 12),
            _legend(Colors.cyanAccent, 'Slave'),
          ]),
          const SizedBox(height: 6),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: minT,
                maxX: maxT,
                minY: minY,
                maxY: maxY,
                clipData: const FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: Colors.white10, strokeWidth: 0.5),
                  getDrawingVerticalLine: (_) =>
                      const FlLine(color: Colors.white10, strokeWidth: 0.5),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (v, _) => Text(v.toStringAsFixed(0),
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 9)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 16,
                      getTitlesWidget: (v, _) => Text('${v.toStringAsFixed(1)}s',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 9)),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  if (masterSpots.isNotEmpty)
                    LineChartBarData(
                      spots: masterSpots,
                      isCurved: false,
                      color: Colors.blueAccent,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                  if (slaveSpots.isNotEmpty)
                    LineChartBarData(
                      spots: slaveSpots,
                      isCurved: false,
                      color: Colors.cyanAccent,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      dashArray: [6, 3],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 20, height: 2, color: color),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: color, fontSize: 10)),
    ],
  );
}
