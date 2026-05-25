// PLCopen Motion FB base class
// All motion FBs share these standard outputs and edge-detection behavior.
//
// IMPORTANT: In PLCopen, the Execute input uses rising-edge detection.
//   - Command starts on the 0→1 transition of Execute
//   - Done/Error outputs stay TRUE until Execute goes back to FALSE
//   - This mirrors how real PLC cyclic execution works

import '../axis_model.dart';

abstract class MotionFB {
  // ── Standard inputs ──
  bool execute = false;

  // ── Standard outputs (PLCopen Part 1, Section 5.2) ──
  bool done = false;          // Command completed successfully
  bool busy = false;          // FB is executing (not necessarily moving the axis)
  bool active = false;        // FB is currently controlling the axis
  bool commandAborted = false; // Aborted by a higher-priority command
  bool error = false;
  int errorId = 0;

  // ── Edge detection internal state ──
  bool _prevExecute = false;

  // No leading underscore so subclasses in other files can access these
  bool get risingEdge => execute && !_prevExecute;
  bool get fallingEdge => !execute && _prevExecute;

  // Called every PLC cycle
  void update(AxisModel axis, double dt) {
    onUpdate(axis, dt);

    // Clear Done/Error/Aborted when Execute goes FALSE (PLCopen behavior)
    if (fallingEdge) {
      if (done || error || commandAborted) {
        _clearOutputs();
      }
    }

    _prevExecute = execute;
  }

  // Subclasses implement their logic here
  void onUpdate(AxisModel axis, double dt);

  // Called by AxisModel when a newer command interrupts this one
  void abort() {
    commandAborted = true;
    busy = false;
    active = false;
    done = false;
  }

  void _clearOutputs() {
    done = false;
    busy = false;
    active = false;
    commandAborted = false;
    error = false;
    errorId = 0;
  }

  void setError(int id) {
    error = true;
    errorId = id;
    busy = false;
    active = false;
  }

  // Human-readable name for display
  String get fbName;

  // ST code example to display in the UI
  String get stExample;
}
