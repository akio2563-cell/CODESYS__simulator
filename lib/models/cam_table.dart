// Cam Table - Electronic cam profile
//
// A cam table maps master axis position (0°..360°) to slave axis position.
// The slave follows the cam curve synchronized with master rotation.
//
// Interpolation: cubic spline for smooth motion (low jerk)
//
// Standard cam curve types (for packaging/printing machines):
//   - Modified Sine (MS):    smooth, low jerk, widely used
//   - Modified Trapezoid:    higher throughput, more jerk
//   - Cycloidal:             very smooth, lower speed

import 'dart:math' as math;

class CamPoint {
  final double masterPos; // Master position (0..360 degrees)
  final double slavePos;  // Slave position (user units)
  const CamPoint(this.masterPos, this.slavePos);
}

class CamTable {
  final String name;
  final List<CamPoint> points;
  final bool periodic; // True: wraps at 360°

  const CamTable({
    required this.name,
    required this.points,
    this.periodic = true,
  });

  // Interpolate slave position at given master position using linear interpolation
  double interpolate(double masterPos) {
    final pos = periodic ? masterPos % 360.0 : masterPos.clamp(0.0, 360.0);

    if (points.isEmpty) return 0.0;
    if (points.length == 1) return points.first.slavePos;

    // Find surrounding points
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      if (pos >= p0.masterPos && pos <= p1.masterPos) {
        final t = (pos - p0.masterPos) / (p1.masterPos - p0.masterPos);
        // Cubic Hermite interpolation (smooth S-curve between points)
        final t2 = t * t;
        final t3 = t2 * t;
        final h00 = 2 * t3 - 3 * t2 + 1;
        final h10 = t3 - 2 * t2 + t;
        final h01 = -2 * t3 + 3 * t2;
        final h11 = t3 - t2;
        // Tangents: use finite differences
        final m0 = _tangent(i);
        final m1 = _tangent(i + 1);
        final span = p1.masterPos - p0.masterPos;
        return h00 * p0.slavePos + h10 * span * m0 +
               h01 * p1.slavePos + h11 * span * m1;
      }
    }

    // Wrap around for periodic cams
    if (periodic && pos >= points.last.masterPos) {
      final p0 = points.last;
      final p1 = points.first;
      final t = (pos - p0.masterPos) / (360.0 - p0.masterPos + p1.masterPos);
      return p0.slavePos + t * (p1.slavePos - p0.slavePos);
    }

    return points.last.slavePos;
  }

  double _tangent(int i) {
    if (points.length < 2) return 0.0;
    if (i == 0) {
      return (points[1].slavePos - points[0].slavePos) /
             (points[1].masterPos - points[0].masterPos);
    }
    if (i >= points.length - 1) {
      final n = points.length - 1;
      return (points[n].slavePos - points[n - 1].slavePos) /
             (points[n].masterPos - points[n - 1].masterPos);
    }
    return (points[i + 1].slavePos - points[i - 1].slavePos) /
           (points[i + 1].masterPos - points[i - 1].masterPos);
  }

  // ── Preset cam curves ──────────────────────────────────────────────

  // Simple sine wave: slave = amplitude * sin(master°)
  static CamTable sineWave({double amplitude = 100.0}) {
    final pts = List.generate(37, (i) {
      final deg = i * 10.0;
      return CamPoint(deg, amplitude * math.sin(deg * math.pi / 180.0));
    });
    return CamTable(name: 'Sine Wave', points: pts);
  }

  // Modified sine (MS) cam - popular in packaging machinery
  // One full stroke (0→amplitude→0) over 360° master rotation
  static CamTable modifiedSine({double stroke = 100.0}) {
    final pts = <CamPoint>[];
    for (int i = 0; i <= 36; i++) {
      final theta = i / 36.0; // 0..1
      // Modified sine motion law
      double y;
      if (theta < 1.0 / 8.0) {
        y = stroke * (theta / (2.0 * math.pi / 8.0) -
            math.sin(2.0 * math.pi * theta / (1.0 / 4.0)) /
            (2.0 * math.pi / (1.0 / 4.0)));
      } else if (theta < 7.0 / 8.0) {
        y = stroke * (0.5 + (4.0 / (3.0 * math.pi)) *
            math.sin(math.pi * (theta - 1.0 / 8.0) / (3.0 / 4.0)));
      } else {
        y = stroke * (1.0 - (theta - 7.0 / 8.0) / (2.0 * math.pi / 8.0) +
            math.sin(2.0 * math.pi * (theta - 7.0 / 8.0) / (1.0 / 4.0)) /
            (2.0 * math.pi / (1.0 / 4.0)));
      }
      pts.add(CamPoint(theta * 360.0, y.clamp(0.0, stroke)));
    }
    return CamTable(name: 'Modified Sine', points: pts);
  }

  // Box cam: dwell (flat) → rise → dwell → fall
  static CamTable boxCam({double stroke = 100.0}) {
    return CamTable(
      name: 'Box Cam (Dwell-Rise-Dwell-Fall)',
      points: [
        const CamPoint(0, 0),
        const CamPoint(60, 0),     // Dwell at 0
        CamPoint(120, stroke),     // Rise
        CamPoint(180, stroke),     // Dwell at top
        CamPoint(240, stroke),
        CamPoint(300, 0),          // Fall
        const CamPoint(360, 0),
      ],
    );
  }

  // Linear rise: slave position = master_angle / 360 * stroke (like a lead screw)
  static CamTable linearRise({double stroke = 100.0}) {
    return CamTable(
      name: 'Linear Rise',
      points: [
        const CamPoint(0, 0),
        CamPoint(360, stroke),
      ],
      periodic: false,
    );
  }
}
