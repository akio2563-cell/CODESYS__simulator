// SimulationProvider - Central state for the simulation
//
// Holds axes, FBs, and the PLC runtime.
// UI widgets listen to this via Provider/ChangeNotifier.

import 'package:flutter/foundation.dart';
import '../models/axis_model.dart';
import '../models/cam_table.dart';
import '../models/fbs/mc_power.dart';
import '../models/fbs/mc_move_absolute.dart';
import '../models/fbs/mc_move_relative.dart';
import '../models/fbs/mc_move_velocity.dart';
import '../models/fbs/mc_stop.dart';
import '../models/fbs/mc_home.dart';
import '../models/fbs/mc_gear_in.dart';
import '../models/fbs/mc_cam_in.dart';
import '../simulation/plc_runtime.dart';

class SimulationProvider extends ChangeNotifier {
  final PlcRuntime runtime = PlcRuntime();

  // ── FB Lab: single axis sandbox ──
  final AxisModel axis1 = AxisModel('Axis 1');

  // One instance of each FB type (like real PLC variable declarations)
  final MC_Power      fbPower    = MC_Power();
  final MC_Home       fbHome     = MC_Home();
  final MC_MoveAbsolute fbMoveAbs = MC_MoveAbsolute();
  final MC_MoveRelative fbMoveRel = MC_MoveRelative();
  final MC_MoveVelocity fbMoveVel = MC_MoveVelocity();
  final MC_Stop       fbStop     = MC_Stop();

  // ── Sync Demo: master + slave axes ──
  final AxisModel masterAxis = AxisModel('Master');
  final AxisModel slaveAxis  = AxisModel('Slave');

  final MC_Power masterPower = MC_Power();
  final MC_Power slavePower  = MC_Power();
  final MC_MoveVelocity masterVel = MC_MoveVelocity();
  final MC_GearIn fbGearIn        = MC_GearIn();
  final MC_CamIn  fbCamIn         = MC_CamIn();
  final MC_Stop   masterStop      = MC_Stop();
  final MC_Stop   slaveStop       = MC_Stop();

  // ── Cam Demo settings ──
  CamTable _activeCamTable = CamTable.modifiedSine();
  CamTable get activeCamTable => _activeCamTable;

  // Currently selected FB in FB Lab
  int selectedFbIndex = 0;

  SimulationProvider() {
    fbGearIn.master = masterAxis;
    fbCamIn.master  = masterAxis;
    fbCamIn.camTable = _activeCamTable;

    runtime.addCallback(_plcCycle);
    runtime.start();
  }

  @override
  void dispose() {
    runtime.stop();
    super.dispose();
  }

  // ── PLC Cycle: runs every 10ms ──────────────────────────────────────
  void _plcCycle(double dt, double simTime) {
    // FB Lab axis program
    _runFbLabProgram(dt, simTime);

    // Sync demo program
    _runSyncProgram(dt, simTime);

    notifyListeners();
  }

  void _runFbLabProgram(double dt, double simTime) {
    // Call FBs in order (like PLC program execution)
    fbPower.update(axis1, dt);
    fbHome.update(axis1, dt);
    fbMoveAbs.update(axis1, dt);
    fbMoveRel.update(axis1, dt);
    fbMoveVel.update(axis1, dt);
    fbStop.update(axis1, dt);

    // Update axis physics
    axis1.update(dt, simTime);
  }

  void _runSyncProgram(double dt, double simTime) {
    masterPower.update(masterAxis, dt);
    slavePower.update(slaveAxis, dt);
    masterVel.update(masterAxis, dt);
    masterStop.update(masterAxis, dt);
    fbGearIn.update(slaveAxis, dt);
    fbCamIn.update(slaveAxis, dt);
    slaveStop.update(slaveAxis, dt);

    masterAxis.update(dt, simTime);
    slaveAxis.update(dt, simTime);
  }

  // ── FB Lab controls ──────────────────────────────────────────────────

  void setAxisPower(bool enabled) {
    fbPower.enable = enabled;
    if (!enabled) {
      // Also abort any running motions
      fbMoveAbs.execute = false;
      fbMoveRel.execute = false;
      fbMoveVel.execute = false;
      fbStop.execute = false;
    }
  }

  void triggerMoveAbsolute({
    required double position,
    required double velocity,
    required double accel,
    required double decel,
  }) {
    fbMoveAbs.position = position;
    fbMoveAbs.velocity = velocity;
    fbMoveAbs.acceleration = accel;
    fbMoveAbs.deceleration = decel;
    fbMoveAbs.execute = true;
    // Auto-clear after one cycle (rising edge)
    Future.delayed(const Duration(milliseconds: 20), () {
      // Leave execute=true so Done stays visible until user clears
    });
  }

  void clearMoveAbsolute() => fbMoveAbs.execute = false;

  void triggerMoveRelative({
    required double distance,
    required double velocity,
    required double accel,
    required double decel,
  }) {
    fbMoveRel.distance = distance;
    fbMoveRel.velocity = velocity;
    fbMoveRel.acceleration = accel;
    fbMoveRel.deceleration = decel;
    fbMoveRel.execute = true;
  }

  void clearMoveRelative() => fbMoveRel.execute = false;

  void triggerMoveVelocity({
    required double velocity,
    required double acceleration,
    required bool positive,
  }) {
    fbMoveVel.velocity = velocity;
    fbMoveVel.acceleration = acceleration;
    fbMoveVel.direction = positive;
    fbMoveVel.execute = true;
  }

  void clearMoveVelocity() => fbMoveVel.execute = false;

  void triggerStop({required double decel}) {
    fbStop.deceleration = decel;
    fbStop.execute = true;
  }

  void clearStop() => fbStop.execute = false;

  void triggerHome() {
    fbHome.execute = true;
  }

  void clearHome() => fbHome.execute = false;

  void resetAxis() {
    axis1.resetError();
    fbPower.enable = false;
    fbMoveAbs.execute = false;
    fbMoveRel.execute = false;
    fbMoveVel.execute = false;
    fbStop.execute = false;
    fbHome.execute = false;
  }

  void clearWaveform() {
    axis1.waveform.clear();
    masterAxis.waveform.clear();
    slaveAxis.waveform.clear();
  }

  // ── Sync demo controls ───────────────────────────────────────────────

  void setMasterPower(bool en) => masterPower.enable = en;
  void setSlavePower(bool en) => slavePower.enable = en;

  void startMaster({required double velocity}) {
    masterVel.velocity = velocity;
    masterVel.direction = true;
    masterVel.acceleration = 200.0;
    masterVel.execute = true;
  }

  void stopMaster() {
    masterVel.execute = false;
    masterStop.deceleration = 500.0;
    masterStop.execute = true;
    Future.delayed(const Duration(milliseconds: 2000), () {
      masterStop.execute = false;
    });
  }

  void startGearIn({required int num, required int den}) {
    fbGearIn.ratioNumerator = num;
    fbGearIn.ratioDenominator = den;
    fbCamIn.execute = false; // release cam if active
    fbGearIn.execute = true;
  }

  void startCamIn() {
    fbGearIn.execute = false;
    fbCamIn.camTable = _activeCamTable;
    fbCamIn.execute = true;
  }

  void stopSync() {
    fbGearIn.execute = false;
    fbCamIn.execute = false;
    slaveStop.deceleration = 1000.0;
    slaveStop.execute = true;
    Future.delayed(const Duration(milliseconds: 2000), () {
      slaveStop.execute = false;
    });
  }

  void setCamTable(CamTable table) {
    _activeCamTable = table;
    fbCamIn.camTable = table;
    notifyListeners();
  }
}
