// PLC Runtime - Simulates cyclic PLC task execution
//
// Real PLCs execute their program in a fixed cycle (e.g., 1ms, 4ms, 10ms).
// Each cycle:
//   1. Read inputs
//   2. Execute PLC program (all FBs called in order)
//   3. Write outputs
//
// This runtime simulates a 10ms cycle (100Hz) using a Dart Timer.
// All motion physics and FB state machines are updated at this rate.

import 'dart:async';

class PlcRuntime {
  static const double cycleTimeSeconds = 0.010; // 10ms cycle
  static const int cycleTimeMs = 10;

  Timer? _timer;
  double _simTime = 0.0;

  bool get isRunning => _timer != null && _timer!.isActive;
  double get simTime => _simTime;

  // Registered cycle callbacks (each provider/module adds its update here)
  final List<void Function(double dt, double simTime)> _callbacks = [];

  void addCallback(void Function(double dt, double simTime) cb) {
    _callbacks.add(cb);
  }

  void removeCallback(void Function(double dt, double simTime) cb) {
    _callbacks.remove(cb);
  }

  void start() {
    if (isRunning) return;
    _timer = Timer.periodic(
      const Duration(milliseconds: cycleTimeMs),
      (_) => _cycle(),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void reset() {
    stop();
    _simTime = 0.0;
  }

  void _cycle() {
    _simTime += cycleTimeSeconds;
    for (final cb in _callbacks) {
      cb(cycleTimeSeconds, _simTime);
    }
  }
}
