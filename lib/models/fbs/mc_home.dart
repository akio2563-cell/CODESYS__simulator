// MC_Home - Execute homing sequence
//
// In real systems this moves the axis to a reference switch/marker.
// For simulation: moves toward 0 at low speed, sets position reference.

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_Home extends MotionFB {
  double homingVelocity = 20.0;
  double position = 0.0; // Home position value (usually 0)

  MotionProfile? _profile;
  double _elapsed = 0.0;

  @override
  String get fbName => 'MC_Home';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }

      axis.abortCurrentCommand();

      _profile = MotionProfile(
        startPos: axis.actualPosition,
        targetPos: position,
        peakVelocity: homingVelocity,
        acceleration: 200.0,
        deceleration: 200.0,
      );
      _elapsed = 0.0;

      axis.state = AxisState.homing;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      done = false;
      commandAborted = false;
      error = false;
    }
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (_profile == null) return;
    _elapsed += dt;
    final s = _profile!.at(_elapsed);
    axis.actualPosition = s.position;
    axis.actualVelocity = s.velocity;

    if (_elapsed >= _profile!.totalTime) {
      axis.actualPosition = position; // Set reference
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
(* MC_Home - 原点復帰 *)
(* 実機では原点スイッチ/エンコーダーマーカーを使用 *)
VAR
  fbHome : MC_Home;
  axis1  : AXIS_REF;
  bHome  : BOOL;
END_VAR

fbHome(
  Axis       := axis1,
  Execute    := bHome,
  Position   := 0.0,          (* 原点位置値 (通常0) *)
  HomingMode := MC_DefaultHoming  (* メーカー依存 *)
);

IF fbHome.Done THEN
  bHome := FALSE;
  (* ここから実動作シーケンス開始 *)
  bAxisHomed := TRUE;
END_IF

(* ホーミングモード (メーカー依存):
   MC_DefaultHoming    : ドライブ内蔵ホーミング
   MC_Direct           : 現在位置を即座に設定 (エンコーダー絶対値など)
   MC_ForceCalibration : 強制キャリブレーション

   起動シーケンス:
   1. MC_Power (Enable=TRUE)
   2. MC_Home  (Execute=TRUE, 完了待ち)
   3. 実動作開始 (MC_MoveAbsoluteなど) *)''';
}
