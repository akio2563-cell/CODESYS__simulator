// MC_MoveRelative - Move axis by relative distance
//
// Same as MC_MoveAbsolute but Distance is relative to the position
// AT THE MOMENT Execute rises (not the target of any running command).

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_MoveRelative extends MotionFB {
  double distance = 50.0;
  double velocity = 100.0;
  double acceleration = 500.0;
  double deceleration = 500.0;

  MotionProfile? _profile;
  double _elapsed = 0.0;

  @override
  String get fbName => 'MC_MoveRelative';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }
      if (axis.state == AxisState.stopping) { setError(0x4002); return; }

      axis.abortCurrentCommand();

      // Target = current position + distance (captured NOW)
      final targetPos = axis.actualPosition + distance;

      _profile = MotionProfile(
        startPos: axis.actualPosition,
        targetPos: targetPos,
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
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (_profile == null) return;
    _elapsed += dt;
    final s = _profile!.at(_elapsed);
    axis.actualPosition = s.position;
    axis.actualVelocity = s.velocity;

    if (_elapsed >= _profile!.totalTime) {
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
(* MC_MoveRelative - 相対位置移動 *)
(* Execute立ち上がり時点の現在位置を起点として距離指定 *)
VAR
  fbMoveRel : MC_MoveRelative;
  axis1     : AXIS_REF;
  bJogPlus  : BOOL;
END_VAR

(* --- ジョグ動作例 (ボタンを押すたびに +50mm 移動) --- *)
fbMoveRel(
  Axis         := axis1,
  Execute      := bJogPlus,
  Distance     := 50.0,           (* 相対距離 mm (負で逆方向) *)
  Velocity     := 80.0,
  Acceleration := 400.0,
  Deceleration := 400.0
);

IF fbMoveRel.Done THEN
  bJogPlus := FALSE;
END_IF

(* Absolute vs Relative の違い:
   MC_MoveAbsolute: Position=200 なら常に座標200mmへ
   MC_MoveRelative: Distance=50  なら現在位置から+50mm

   相対移動を連続実行すると累積していくことに注意。
   移動中に次の相対移動を Execute すると、現在位置基準で計算される。 *)''';
}
