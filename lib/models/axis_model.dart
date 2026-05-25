// PLCopen Motion Control Part 1 - Axis State Machine
// Reference: IEC 61131-3 PLCopen Motion Control Specification v2.0
//
// Axis state transitions:
//   Disabled ──(MC_Power.Enable↑)──► Standstill
//   Standstill ──(MC_Power.Enable↓)──► Disabled
//   Standstill ──(MC_MoveAbsolute.Execute↑)──► DiscreteMotion
//   Standstill ──(MC_MoveVelocity.Execute↑)──► ContinuousMotion
//   Standstill ──(MC_GearIn.Execute↑)──► SynchronizedMotion
//   DiscreteMotion ──(target reached)──► Standstill
//   Any ──(error)──► ErrorStop
//   ErrorStop ──(MC_Reset.Execute↑)──► Standstill

import 'dart:math' as math;

enum AxisState {
  disabled,           // Power off - drive not ready
  standstill,         // Power on, at rest, ready for commands
  homing,             // Executing homing sequence (MC_Home)
  discreteMotion,     // Moving to target position (MC_MoveAbsolute/Relative)
  continuousMotion,   // Moving at constant velocity (MC_MoveVelocity)
  synchronizedMotion, // Following master axis (MC_GearIn / MC_CamIn)
  stopping,           // Decelerating to stop (MC_Stop executing)
  errorStop,          // Error - requires MC_Reset to recover
}

class WaveformPoint {
  final double time;
  final double position;
  final double velocity;
  final AxisState state;
  const WaveformPoint({
    required this.time,
    required this.position,
    required this.velocity,
    required this.state,
  });

  int get stateColor {
    switch (state) {
      case AxisState.disabled:           return 0xFF607D8B;
      case AxisState.standstill:         return 0xFF4CAF50;
      case AxisState.homing:             return 0xFF2196F3;
      case AxisState.discreteMotion:     return 0xFF00BCD4;
      case AxisState.continuousMotion:   return 0xFF9C27B0;
      case AxisState.synchronizedMotion: return 0xFFFF9800;
      case AxisState.stopping:           return 0xFFFF5722;
      case AxisState.errorStop:          return 0xFFF44336;
    }
  }
}

class AxisModel {
  final String name;

  AxisState state = AxisState.disabled;

  // Actual feedback values
  double actualPosition = 0.0;
  double actualVelocity = 0.0;

  // Error status
  bool hasError = false;
  int errorId = 0;
  String errorDescription = '';

  // Axis configuration
  double maxVelocity = 500.0;       // mm/s
  double maxAcceleration = 2000.0;  // mm/s²
  double maxDeceleration = 2000.0;
  double swLimitPos = 99999.0;
  double swLimitNeg = -99999.0;

  // Active motion command callback (set by FB, cleared when done)
  void Function(AxisModel axis, double dt)? _motionHandler;

  // Reference to currently active FB (for abort signaling)
  dynamic activeFb;

  // Waveform history (last 10 s at 100 Hz = 1000 points)
  final List<WaveformPoint> waveform = [];
  static const int maxWaveformPoints = 1000;

  AxisModel(this.name);

  bool get isPowered => state != AxisState.disabled;
  bool get isReady => state == AxisState.standstill;

  String get stateLabel {
    switch (state) {
      case AxisState.disabled:           return 'Disabled';
      case AxisState.standstill:         return 'Standstill';
      case AxisState.homing:             return 'Homing';
      case AxisState.discreteMotion:     return 'Discrete Motion';
      case AxisState.continuousMotion:   return 'Continuous Motion';
      case AxisState.synchronizedMotion: return 'Synchronized Motion';
      case AxisState.stopping:           return 'Stopping';
      case AxisState.errorStop:          return 'Error Stop';
    }
  }

  // State color for UI
  int get stateColor {
    switch (state) {
      case AxisState.disabled:           return 0xFF607D8B; // Blue Grey
      case AxisState.standstill:         return 0xFF4CAF50; // Green
      case AxisState.homing:             return 0xFF2196F3; // Blue
      case AxisState.discreteMotion:     return 0xFF00BCD4; // Cyan
      case AxisState.continuousMotion:   return 0xFF9C27B0; // Purple
      case AxisState.synchronizedMotion: return 0xFFFF9800; // Orange
      case AxisState.stopping:           return 0xFFFF5722; // Deep Orange
      case AxisState.errorStop:          return 0xFFF44336; // Red
    }
  }

  // Called every PLC cycle by PlcRuntime
  void update(double dt, double simTime) {
    if (_motionHandler != null) {
      _motionHandler!(this, dt);
    }

    // Check software limits during motion
    if (isPowered && (actualPosition > swLimitPos || actualPosition < swLimitNeg)) {
      triggerError(0x4321, 'Software limit exceeded: ${actualPosition.toStringAsFixed(1)}');
    }

    waveform.add(WaveformPoint(
      time: simTime,
      position: actualPosition,
      velocity: actualVelocity,
      state: state,
    ));
    if (waveform.length > maxWaveformPoints) {
      waveform.removeAt(0);
    }
  }

  void setMotionHandler(void Function(AxisModel, double)? handler) {
    _motionHandler = handler;
  }

  // Abort current motion command (called when new command interrupts)
  void abortCurrentCommand() {
    if (activeFb != null) {
      (activeFb as dynamic).abort();
      activeFb = null;
    }
    _motionHandler = null;
  }

  void triggerError(int id, String description) {
    hasError = true;
    errorId = id;
    errorDescription = description;
    state = AxisState.errorStop;
    actualVelocity = 0.0;
    _motionHandler = null;
    abortCurrentCommand();
  }

  void resetError() {
    if (state == AxisState.errorStop) {
      hasError = false;
      errorId = 0;
      errorDescription = '';
      state = AxisState.standstill;
    }
  }
}
