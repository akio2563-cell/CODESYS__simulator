// MC_MoveAbsolute - Move axis to absolute target position
//
// PLCopen behavior:
//   Execute ↑ → axis transitions to DiscreteMotion, generates trapezoidal profile
//   Profile complete → Done=TRUE, axis returns to Standstill
//   New command interrupts this → CommandAborted=TRUE
//
// Valid from: Standstill, DiscreteMotion, ContinuousMotion

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_MoveAbsolute extends MotionFB {
  // Inputs
  double position = 100.0;     // Target position [user units]
  double velocity = 100.0;     // Profile velocity [units/s]
  double acceleration = 500.0; // [units/s²]
  double deceleration = 500.0;

  MotionProfile? _profile;
  double _elapsed = 0.0;

  @override
  String get fbName => 'MC_MoveAbsolute';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) {
      setError(axis.errorId);
      return;
    }

    if (risingEdge) {
      // Validate axis state
      if (!axis.isPowered) {
        setError(0x4001); // Axis not enabled
        return;
      }
      if (axis.state == AxisState.stopping) {
        setError(0x4002); // Cannot command while stopping
        return;
      }

      // Abort any currently running command
      axis.abortCurrentCommand();

      // Build trapezoidal profile from current position
      _profile = MotionProfile(
        startPos: axis.actualPosition,
        targetPos: position,
        peakVelocity: velocity.clamp(0.01, axis.maxVelocity),
        acceleration: acceleration.clamp(0.01, axis.maxAcceleration),
        deceleration: deceleration.clamp(0.01, axis.maxDeceleration),
      );
      _elapsed = 0.0;

      axis.state = AxisState.discreteMotion;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      done = false;
      commandAborted = false;
      error = false;
    }

    // Track elapsed for waveform continuity when not actively stepping
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (_profile == null) return;

    _elapsed += dt;

    final state = _profile!.at(_elapsed);
    axis.actualPosition = state.position;
    axis.actualVelocity = state.velocity;

    if (_elapsed >= _profile!.totalTime) {
      // Motion complete
      axis.actualPosition = _profile!.targetPos;
      axis.actualVelocity = 0.0;
      axis.state = AxisState.standstill;
      axis.setMotionHandler(null);
      axis.activeFb = null;

      done = true;
      busy = false;
      active = false;
      _profile = null;
    }
  }

  @override
  String get stExample => r'''
(* MC_MoveAbsolute - 絶対位置移動 *)
(* Standstill → DiscreteMotion → Standstill *)
VAR
  fbMoveAbs : MC_MoveAbsolute;
  axis1     : AXIS_REF;
  bStart    : BOOL;
  fPos      : LREAL := 100.0;  (* 目標位置 mm *)
END_VAR

(* --- サイクリックコール --- *)
fbMoveAbs(
  Axis         := axis1,
  Execute      := bStart,         (* 立ち上がりエッジで起動 *)
  Position     := fPos,
  Velocity     := 100.0,          (* mm/s *)
  Acceleration := 500.0,          (* mm/s² *)
  Deceleration := 500.0,
  Direction    := MC_Positive_Direction
);

(* 完了・エラー処理 *)
IF fbMoveAbs.Done THEN
  bStart := FALSE;     (* Execute を落とすと Done もクリア *)
  (* 次のシーケンスへ *)
ELSIF fbMoveAbs.CommandAborted THEN
  (* 別のコマンドに割り込まれた *)
  bStart := FALSE;
ELSIF fbMoveAbs.Error THEN
  nErrorCode := fbMoveAbs.ErrorID;
  bStart := FALSE;
END_IF

(* ポイント:
   - Execute は立ち上がりエッジ検出。ずっとTRUEのままでも
     1回しか起動しない (ワンショット動作)。
   - Done=TRUE の間は Execute=FALSE にしないと Done がクリアされない。
   - 移動中に別の MC_Move系FBを起動すると CommandAborted=TRUE。 *)''';
}
