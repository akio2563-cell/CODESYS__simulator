// MC_Stop - Controlled deceleration to velocity=0
//
// PLCopen behavior:
//   Execute ↑ → axis decelerates to 0, transitions to Stopping state
//   When velocity=0 → Done=TRUE, axis STAYS in Stopping state
//   Execute ↓ → axis transitions from Stopping back to Standstill
//
// IMPORTANT: While Execute=TRUE and Done=TRUE, no other motion command is accepted.
// This is a safety interlock - the operator must release Execute to resume motion.

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_Stop extends MotionFB {
  double deceleration = 500.0;

  VelocityRamp? _ramp;

  @override
  String get fbName => 'MC_Stop';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }

      // MC_Stop overrides any running command
      axis.abortCurrentCommand();

      _ramp = VelocityRamp(
        startVelocity: axis.actualVelocity,
        targetVelocity: 0.0,
        acceleration: deceleration, // "acceleration" in the ramp = deceleration rate
      );

      axis.state = AxisState.stopping;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      done = false;
      commandAborted = false;
      error = false;
    }

    // While Execute=FALSE after Done, transition to Standstill
    if (fallingEdge && done) {
      if (axis.state == AxisState.stopping) {
        axis.state = AxisState.standstill;
        axis.setMotionHandler(null);
        axis.activeFb = null;
      }
    }
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (_ramp == null) return;

    final vel = _ramp!.step(dt);
    axis.actualVelocity = vel;
    axis.actualPosition += vel * dt;

    if (_ramp!.isDone) {
      axis.actualVelocity = 0.0;
      // Stay in Stopping state until Execute goes FALSE
      done = true;
      busy = false;
      active = false;
      _ramp = null;
      // Don't clear motion handler - axis stays locked in stopping state
    }
  }

  @override
  String get stExample => r'''
(* MC_Stop - 制御停止 (最も重要なFBの一つ) *)
VAR
  fbStop : MC_Stop;
  axis1  : AXIS_REF;
  bStop  : BOOL;
END_VAR

(* MC_Stop はレベル信号で動作 *)
fbStop(
  Axis         := axis1,
  Execute      := bStop,
  Deceleration := 2000.0   (* 急停止 mm/s² *)
);

IF fbStop.Done THEN
  (* 速度=0 で静止 → Stopping 状態でロック中 *)
  (* Execute を FALSE にするまで他コマンド不可 *)
  bStop := FALSE;          (* これで Standstill に戻る *)
END_IF

(* MC_Stop vs MC_Halt の違い:
   MC_Stop: Done後 Execute=FALSE するまで Stopping ステートでロック
            → 安全用途 (非常停止ボタンなど)
   MC_Halt: Done後 即 Standstill に戻る
            → 通常のシーケンス停止

   使い分け:
   ・安全回路やEストップ → MC_Stop
   ・通常のプログラム停止 → MC_Halt
   ・シーケンス終端     → MC_MoveAbsolute の Done で自然停止 *)''';
}
