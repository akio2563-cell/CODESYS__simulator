// Trapezoidal velocity profile calculator
// Used by MC_MoveAbsolute and MC_MoveRelative
//
// Profile phases:
//   Phase 1 (Acceleration): v ramps from 0 → peakVel
//   Phase 2 (Constant):     v stays at peakVel  (may be zero in triangular profile)
//   Phase 3 (Deceleration): v ramps from peakVel → 0
//
//                 peakVel
//              ___________
//             /           \      ← Trapezoid (normal)
//            /             \
//   0 ──────/               \──── 0
//
//           /\                   ← Triangle (distance too short)
//          /  \
//   0 ────/    \──── 0

import 'dart:math' as math;

class MotionProfile {
  final double startPos;
  final double targetPos;
  final double peakVelocity;   // max velocity for this move
  final double acceleration;
  final double deceleration;

  late final double _direction;     // +1 or -1
  late final double _absDistance;
  late final double _peakVel;       // actual peak (may be < peakVelocity for triangle)

  late final double _accelTime;
  late final double _constTime;
  late final double _decelTime;
  late final double _totalTime;

  late final double _accelDist;
  late final double _constDist;

  MotionProfile({
    required this.startPos,
    required this.targetPos,
    required this.peakVelocity,
    required this.acceleration,
    required this.deceleration,
  }) {
    _calculate();
  }

  double get totalTime => _totalTime;
  bool get isComplete => _totalTime <= 0;

  void _calculate() {
    _direction = (targetPos - startPos) >= 0 ? 1.0 : -1.0;
    _absDistance = (targetPos - startPos).abs();

    if (_absDistance < 1e-6) {
      _peakVel = 0;
      _accelTime = 0;
      _constTime = 0;
      _decelTime = 0;
      _totalTime = 0;
      _accelDist = 0;
      _constDist = 0;
      return;
    }

    // Distance needed for full trapezoid at peakVelocity
    final dAccel = (peakVelocity * peakVelocity) / (2.0 * acceleration);
    final dDecel = (peakVelocity * peakVelocity) / (2.0 * deceleration);

    if (dAccel + dDecel > _absDistance) {
      // Triangular profile - insufficient distance to reach peakVelocity
      // peakVel² / (2a) + peakVel² / (2d) = absDistance
      // peakVel² * (1/(2a) + 1/(2d)) = absDistance
      // peakVel = sqrt(absDistance * 2*a*d / (a+d))
      _peakVel = math.sqrt(_absDistance * 2.0 * acceleration * deceleration /
                           (acceleration + deceleration));
      _accelTime = _peakVel / acceleration;
      _decelTime = _peakVel / deceleration;
      _constTime = 0.0;
      _accelDist = _peakVel * _accelTime / 2.0;
      _constDist = 0.0;
    } else {
      // Trapezoidal profile
      _peakVel = peakVelocity;
      _accelTime = _peakVel / acceleration;
      _decelTime = _peakVel / deceleration;
      _accelDist = _peakVel * _accelTime / 2.0;
      _constDist = _absDistance - _accelDist - dDecel;
      _constTime = _constDist / _peakVel;
    }

    _totalTime = _accelTime + _constTime + _decelTime;
  }

  // Returns position and velocity at elapsed time t
  ({double position, double velocity}) at(double t) {
    if (_totalTime <= 0 || t >= _totalTime) {
      return (position: targetPos, velocity: 0.0);
    }
    if (t <= 0) {
      return (position: startPos, velocity: 0.0);
    }

    double relPos;
    double vel;

    if (t <= _accelTime) {
      // Acceleration phase: v = a*t, x = ½at²
      vel = acceleration * t;
      relPos = 0.5 * acceleration * t * t;
    } else if (t <= _accelTime + _constTime) {
      // Constant velocity phase
      final dt = t - _accelTime;
      vel = _peakVel;
      relPos = _accelDist + _peakVel * dt;
    } else {
      // Deceleration phase: v = peakVel - d*(t-t0), x = peakVel*dt - ½d*dt²
      final dt = t - _accelTime - _constTime;
      vel = _peakVel - deceleration * dt;
      relPos = _accelDist + _constDist + _peakVel * dt - 0.5 * deceleration * dt * dt;
    }

    return (
      position: startPos + _direction * relPos.clamp(0.0, _absDistance),
      velocity: _direction * vel.clamp(0.0, _peakVel),
    );
  }
}

// Ramp to velocity profile (for MC_MoveVelocity and stopping)
class VelocityRamp {
  final double startVelocity;
  final double targetVelocity;
  final double acceleration; // always positive, rate of change
  double _elapsed = 0.0;

  VelocityRamp({
    required this.startVelocity,
    required this.targetVelocity,
    required this.acceleration,
  });

  double get elapsed => _elapsed;
  double get rampTime => (targetVelocity - startVelocity).abs() / acceleration;
  bool get isDone => _elapsed >= rampTime;

  double get currentVelocity {
    if (isDone) return targetVelocity;
    final dir = targetVelocity > startVelocity ? 1.0 : -1.0;
    return startVelocity + dir * acceleration * _elapsed;
  }

  double step(double dt) {
    _elapsed += dt;
    return currentVelocity;
  }
}
