// MC_Power - Enable axis power
//
// PLCopen behavior:
//   Enable ↑ → Status becomes TRUE, axis transitions Disabled → Standstill
//   Enable ↓ → Status becomes FALSE, axis transitions to Disabled
//              (only allowed from Standstill; otherwise error)
//
// In real systems this also controls the drive enable and brake release.

import '../axis_model.dart';
import 'motion_fb_base.dart';

class MC_Power extends MotionFB {
  // MC_Power uses Enable (not Execute) as its primary input
  // We reuse the base 'execute' field as 'Enable' for consistency

  bool get enable => execute;
  set enable(bool v) => execute = v;

  // Outputs
  bool status = false;   // Drive is enabled and ready

  @override
  String get fbName => 'MC_Power';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (risingEdge) {
      // Enable rising: power up the axis
      if (axis.state == AxisState.disabled) {
        axis.state = AxisState.standstill;
        status = true;
        busy = false;
        active = true;
        error = false;
      }
    }

    if (fallingEdge) {
      // Enable falling: power down
      if (axis.state == AxisState.standstill || axis.state == AxisState.errorStop) {
        axis.state = AxisState.disabled;
        status = false;
        active = false;
      } else if (axis.state != AxisState.disabled) {
        // Cannot disable while moving - in real systems this triggers a drive fault
        // For simulation: abort motion and disable
        axis.abortCurrentCommand();
        axis.state = AxisState.disabled;
        axis.actualVelocity = 0.0;
        status = false;
        active = false;
      }
    }

    // Keep status in sync
    status = axis.state != AxisState.disabled && !axis.hasError;
  }

  @override
  String get stExample => r'''
(* MC_Power - 軸パワーON/OFF *)
(* PLCopen Part 1 準拠 *)
VAR
  fbPower : MC_Power;
  axis1   : AXIS_REF;
END_VAR

(* --- サイクリックコール (毎スキャン実行) --- *)
fbPower(
  Axis          := axis1,
  Enable        := bEnableButton,     (* TRUE でパワーON *)
  bRegulatorOn  := TRUE,
  bDriveStart   := TRUE
);

(* 出力確認 *)
IF fbPower.Status THEN
  (* 軸が有効になった → 運動指令を送れる状態 *)
  bAxisReady := TRUE;
END_IF

IF fbPower.Error THEN
  nErrorCode := fbPower.ErrorID;
END_IF

(* 注意: MC_Power はサイクリックFB。
   Enableがレベル信号である点がMC_MoveAbsoluteと異なる。
   ドライブが準備できると Status=TRUE になり
   Standstill 状態に遷移する。 *)''';
}
