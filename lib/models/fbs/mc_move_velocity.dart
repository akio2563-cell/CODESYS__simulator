// MC_MoveVelocity - Move axis at constant velocity (no position target)
//
// PLCopen behavior:
//   Execute ↑ → axis accelerates to Velocity, stays at ContinuousMotion
//   InVelocity=TRUE when target velocity is reached
//   Motion continues until MC_Stop or another command interrupts
//   Execute going FALSE does NOT stop the axis (unlike MC_MoveAbsolute)

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_MoveVelocity extends MotionFB {
  double velocity = 100.0;     // Target velocity [units/s]
  double acceleration = 500.0;
  double deceleration = 500.0; // Used if aborted/stopped
  bool direction = true;       // true = positive, false = negative

  // Extra output: velocity reached
  bool inVelocity = false;

  VelocityRamp? _ramp;
  double _currentVel = 0.0;

  @override
  String get fbName => 'MC_MoveVelocity';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }
      if (axis.state == AxisState.stopping) { setError(0x4002); return; }

      axis.abortCurrentCommand();

      final targetVel = (direction ? 1.0 : -1.0) * velocity.abs();
      _currentVel = axis.actualVelocity;
      _ramp = VelocityRamp(
        startVelocity: _currentVel,
        targetVelocity: targetVel,
        acceleration: acceleration,
      );

      axis.state = AxisState.continuousMotion;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      inVelocity = false;
      done = false;
      commandAborted = false;
      error = false;
    }
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (_ramp == null) return;

    _currentVel = _ramp!.step(dt);
    axis.actualVelocity = _currentVel;
    axis.actualPosition += _currentVel * dt;

    if (_ramp!.isDone) {
      inVelocity = true;
      // Keep moving at constant velocity - no automatic stop
    }
  }

  @override
  void abort() {
    super.abort();
    inVelocity = false;
    _ramp = null;
  }

  @override
  String get stExample => r'''
(* MC_MoveVelocity - 速度制御モード *)
(* 目標位置なし。MC_Stop で停止するまで走り続ける *)
VAR
  fbMoveVel : MC_MoveVelocity;
  fbStop    : MC_Stop;
  axis1     : AXIS_REF;
  bRun      : BOOL;
  bStop     : BOOL;
END_VAR

(* 速度運転開始 *)
fbMoveVel(
  Axis         := axis1,
  Execute      := bRun,
  Velocity     := 200.0,     (* mm/s *)
  Acceleration := 1000.0,
  Direction    := MC_Positive_Direction
);

(* 注意: Execute=FALSEにしても止まらない! *)
(* 止めるには MC_Stop を使う *)
fbStop(
  Axis        := axis1,
  Execute     := bStop,
  Deceleration := 1000.0
);

IF fbMoveVel.InVelocity THEN
  (* 目標速度に到達 - コンベア制御などで使用 *)
END_IF

IF fbStop.Done THEN
  bStop := FALSE;
  bRun  := FALSE;
END_IF

(* 使用例:
   - コンベア・巻取り機など位置管理不要な搬送
   - 手動ジョグ (Velocityを低めに設定)
   - 同期準備中のプリランニング *)''';
}
