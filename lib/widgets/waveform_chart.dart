import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/axis_model.dart';

class WaveformChart extends StatelessWidget {
  final List<WaveformPoint> waveform;
  final double timeWindow; // seconds to display
  final double? simTime;

  const WaveformChart({
    super.key,
    required this.waveform,
    this.timeWindow = 10.0,
    this.simTime,
  });

  @override
  Widget build(BuildContext context) {
    if (waveform.isEmpty) {
      return const Center(
        child: Text('Run the simulation to see waveforms',
            style: TextStyle(color: Colors.white38)),
      );
    }

    final maxTime = waveform.last.time;
    final minTime = (maxTime - timeWindow).clamp(0.0, double.infinity);

    final visible = waveform.where((p) => p.time >= minTime).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    // Compute position Y range
    double minPos = visible.map((p) => p.position).reduce((a, b) => a < b ? a : b);
    double maxPos = visible.map((p) => p.position).reduce((a, b) => a > b ? a : b);
    final posRange = (maxPos - minPos).abs();
    if (posRange < 10) { minPos -= 10; maxPos += 10; }
    final posPad = posRange * 0.1 + 5;

    // Compute velocity Y range
    double minVel = visible.map((p) => p.velocity).reduce((a, b) => a < b ? a : b);
    double maxVel = visible.map((p) => p.velocity).reduce((a, b) => a > b ? a : b);
    final velRange = (maxVel - minVel).abs();
    if (velRange < 10) { minVel -= 10; maxVel += 10; }
    final velPad = velRange * 0.1 + 5;

    return Column(
      children: [
        // Position chart
        Expanded(
          child: _buildChart(
            label: 'Position [mm]',
            color: const Color(0xFF00E5FF),
            points: visible.map((p) => FlSpot(p.time, p.position)).toList(),
            minX: minTime,
            maxX: maxTime,
            minY: minPos - posPad,
            maxY: maxPos + posPad,
            stateColors: visible,
          ),
        ),
        const SizedBox(height: 4),
        // Velocity chart
        Expanded(
          child: _buildChart(
            label: 'Velocity [mm/s]',
            color: const Color(0xFFFFD740),
            points: visible.map((p) => FlSpot(p.time, p.velocity)).toList(),
            minX: minTime,
            maxX: maxTime,
            minY: minVel - velPad,
            maxY: maxVel + velPad,
            stateColors: null,
          ),
        ),
      ],
    );
  }

  Widget _buildChart({
    required String label,
    required Color color,
    required List<FlSpot> points,
    required double minX,
    required double maxX,
    required double minY,
    required double maxY,
    List<WaveformPoint>? stateColors,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                clipData: const FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: (maxY - minY) / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.white10, strokeWidth: 0.5),
                  getDrawingVerticalLine: (_) => FlLine(
                      color: Colors.white10, strokeWidth: 0.5),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (v, _) => Text(
                        v.toStringAsFixed(0),
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 9),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 16,
                      getTitlesWidget: (v, _) => Text(
                        '${v.toStringAsFixed(1)}s',
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 9),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: points,
                    isCurved: false,
                    color: color,
                    barWidth: 1.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: color.withOpacity(0.08),
                    ),
                  ),
                ],
                // State color segments
                extraLinesData: stateColors != null
                    ? ExtraLinesData(extraLinesOnTop: false)
                    : null,
              ),
            ),
          ),
          // State band
          if (stateColors != null) _buildStateBand(stateColors, minX, maxX),
        ],
      ),
    );
  }

  Widget _buildStateBand(
      List<WaveformPoint> points, double minX, double maxX) {
    if (points.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 12,
      child: LayoutBuilder(builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        final range = maxX - minX;
        if (range <= 0) return const SizedBox.shrink();
        return Stack(
          children: [
            for (int i = 0; i < points.length - 1; i++)
              Positioned(
                left: ((points[i].time - minX) / range * w).clamp(0, w),
                width: (((points[i + 1].time - points[i].time) / range) * w)
                    .clamp(0, w),
                top: 0,
                bottom: 0,
                child: Container(
                  color: Color(points[i].stateColor).withOpacity(0.7),
                ),
              ),
          ],
        );
      }),
    );
  }
}
