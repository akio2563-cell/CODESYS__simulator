import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/simulation_provider.dart';
import '../models/cam_table.dart';
import '../widgets/waveform_chart.dart';
import '../widgets/axis_status_panel.dart';
import '../widgets/st_code_view.dart';

class CamDemoScreen extends StatefulWidget {
  const CamDemoScreen({super.key});

  @override
  State<CamDemoScreen> createState() => _CamDemoScreenState();
}

class _CamDemoScreenState extends State<CamDemoScreen> {
  final _masterVelCtrl = TextEditingController(text: '36.0');

  final List<({String name, CamTable Function() builder})> _camPresets = [
    (name: 'Modified Sine', builder: () => CamTable.modifiedSine()),
    (name: 'Sine Wave',     builder: () => CamTable.sineWave()),
    (name: 'Box Cam',       builder: () => CamTable.boxCam()),
    (name: 'Linear Rise',  builder: () => CamTable.linearRise()),
  ];
  int _selectedPreset = 0;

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
          width: 280,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AxisStatusPanel(axis: sim.masterAxis, title: 'Master Axis'),
                const SizedBox(height: 8),
                AxisStatusPanel(axis: sim.slaveAxis, title: 'Slave Axis (Cam)'),
                const SizedBox(height: 12),

                // Power controls
                _SectionHeader(label: 'Power'),
                Row(children: [
                  Expanded(child: _toggleBtn('Master', sim.masterAxis.isPowered,
                      () => sim.setMasterPower(!sim.masterAxis.isPowered))),
                  const SizedBox(width: 6),
                  Expanded(child: _toggleBtn('Slave', sim.slaveAxis.isPowered,
                      () => sim.setSlavePower(!sim.slaveAxis.isPowered))),
                ]),
                const SizedBox(height: 12),

                // Cam preset selector
                _SectionHeader(label: 'Cam Table'),
                ...List.generate(_camPresets.length, (i) => RadioListTile<int>(
                  title: Text(_camPresets[i].name,
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  value: i,
                  groupValue: _selectedPreset,
                  dense: true,
                  activeColor: Colors.orangeAccent,
                  onChanged: (v) {
                    setState(() => _selectedPreset = v!);
                    sim.setCamTable(_camPresets[v!].builder());
                  },
                )),
                const SizedBox(height: 12),

                // Master velocity
                _SectionHeader(label: 'Master Velocity [°/s]'),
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
                  ),
                ),
                const SizedBox(height: 8),

                // Action buttons
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: sim.masterAxis.isPowered
                        ? () => sim.startMaster(
                            velocity: double.tryParse(_masterVelCtrl.text) ?? 36)
                        : null,
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Start Master'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.withOpacity(0.3),
                      foregroundColor: Colors.blueAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (sim.masterAxis.isPowered && sim.slaveAxis.isPowered)
                        ? sim.startCamIn
                        : null,
                    icon: const Icon(Icons.sync, size: 16),
                    label: const Text('Start MC_CamIn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.withOpacity(0.3),
                      foregroundColor: Colors.orangeAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: sim.stopSync,
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text('Stop Sync'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: sim.clearWaveform,
                  icon: const Icon(Icons.clear, size: 14),
                  label: const Text('Clear Waveform'),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white38,
                      side: const BorderSide(color: Colors.white24)),
                ),

                // InSync indicator
                const SizedBox(height: 12),
                _FbStatusRow(label: 'InSync', value: sim.fbCamIn.inSync),
                _FbStatusRow(label: 'Busy',   value: sim.fbCamIn.busy),
                _FbStatusRow(label: 'Active', value: sim.fbCamIn.active),
              ],
            ),
          ),
        ),

        const SizedBox(width: 12),

        // ── Right: cam curve + waveforms ──
        Expanded(
          child: Column(
            children: [
              // Cam curve visualization
              Expanded(
                flex: 2,
                child: _CamCurveChart(
                  camTable: sim.activeCamTable,
                  masterPos: sim.masterAxis.actualPosition % 360.0,
                ),
              ),
              const SizedBox(height: 8),
              // Master waveform
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Master Waveform',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                    Expanded(
                      child: WaveformChart(waveform: sim.masterAxis.waveform),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Slave waveform
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Slave Waveform',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                    Expanded(
                      child: WaveformChart(waveform: sim.slaveAxis.waveform),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toggleBtn(String label, bool active, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: active
            ? Colors.green.withOpacity(0.3)
            : Colors.grey.withOpacity(0.2),
        foregroundColor: active ? Colors.greenAccent : Colors.white54,
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
      child: Text('$label\n${active ? "ON" : "OFF"}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11)),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white38,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold)),
    );
  }
}

class _FbStatusRow extends StatelessWidget {
  final String label;
  final bool value;
  const _FbStatusRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? Colors.orangeAccent : Colors.white24,
            ),
          ),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  color: value ? Colors.orangeAccent : Colors.white38,
                  fontSize: 12)),
        ],
      ),
    );
  }
}

// ── Cam curve chart ──────────────────────────────────────────────────

class _CamCurveChart extends StatelessWidget {
  final CamTable camTable;
  final double masterPos; // Current master position (0..360)

  const _CamCurveChart({required this.camTable, required this.masterPos});

  @override
  Widget build(BuildContext context) {
    // Generate cam curve points
    final spots = List.generate(361, (i) {
      final slave = camTable.interpolate(i.toDouble());
      return FlSpot(i.toDouble(), slave);
    });

    // Current position marker
    final currentSlave = camTable.interpolate(masterPos);

    double minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 5;
    double maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 5;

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
            Text('Cam Curve: ${camTable.name}',
                style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            const Spacer(),
            Text(
              'Master: ${masterPos.toStringAsFixed(1)}°  '
              'Slave: ${currentSlave.toStringAsFixed(2)} mm',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ]),
          const SizedBox(height: 6),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 360,
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: Colors.white10, strokeWidth: 0.5),
                  getDrawingVerticalLine: (_) =>
                      const FlLine(color: Colors.white10, strokeWidth: 0.5),
                  verticalInterval: 90,
                  horizontalInterval: (maxY - minY) / 4,
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    axisNameWidget: const Text('Master [°]',
                        style: TextStyle(color: Colors.white38, fontSize: 10)),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      interval: 90,
                      getTitlesWidget: (v, _) => Text('${v.toInt()}°',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 9)),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    axisNameWidget: const Text('Slave [mm]',
                        style: TextStyle(color: Colors.white38, fontSize: 10)),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (v, _) => Text(v.toStringAsFixed(0),
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 9)),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                extraLinesData: ExtraLinesData(
                  verticalLines: [
                    VerticalLine(
                      x: masterPos,
                      color: Colors.redAccent,
                      strokeWidth: 1.5,
                      dashArray: [4, 4],
                      label: VerticalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 10),
                        labelResolver: (_) =>
                            ' ${masterPos.toStringAsFixed(0)}°',
                      ),
                    ),
                  ],
                  horizontalLines: [
                    HorizontalLine(
                      y: currentSlave,
                      color: Colors.orangeAccent.withOpacity(0.5),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ],
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Colors.orangeAccent,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.orangeAccent.withOpacity(0.06),
                    ),
                  ),
                  // Current position dot
                  LineChartBarData(
                    spots: [FlSpot(masterPos, currentSlave)],
                    isCurved: false,
                    color: Colors.redAccent,
                    barWidth: 0,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (s, x, bar, index) =>
                          FlDotCirclePainter(
                            radius: 5,
                            color: Colors.redAccent,
                            strokeColor: Colors.white,
                            strokeWidth: 1,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
