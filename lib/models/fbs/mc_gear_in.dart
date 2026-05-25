// MC_GearIn - Electronic gearing (master-slave synchronization)
//
// Slave velocity = Master velocity * RatioNumerator / RatioDenominator
//
// PLCopen behavior:
//   Execute ↑ → slave ramps up to geared velocity (SynchronizedMotion)
//   InGear=TRUE when slave velocity matches the gear ratio
//   Stays synchronized until MC_GearOut or another command interrupts
//
// Example: master=1000 rpm, ratio=2/1 → slave=2000 rpm (2:1 gearing)
//          master=1000 rpm, ratio=1/2 → slave=500  rpm (1:2 reduction)

import '../axis_model.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_GearIn extends MotionFB {
  AxisModel? master;           // Reference to master axis
  int ratioNumerator = 1;      // Gear ratio numerator
  int ratioDenominator = 1;    // Gear ratio denominator
  double acceleration = 500.0; // Synchronization ramp rate

  bool inGear = false; // Slave has reached synchronized state

  VelocityRamp? _syncRamp;
  bool _synced = false;

  double get _gearRatio =>
      ratioNumerator.toDouble() / ratioDenominator.toDouble();

  @override
  String get fbName => 'MC_GearIn';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }
    if (master == null) return;

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }

      axis.abortCurrentCommand();

      // Start ramp from current velocity toward geared master velocity
      final targetVel = master!.actualVelocity * _gearRatio;
      _syncRamp = VelocityRamp(
        startVelocity: axis.actualVelocity,
        targetVelocity: targetVel,
        acceleration: acceleration,
      );
      _synced = false;

      axis.state = AxisState.synchronizedMotion;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      inGear = false;
      done = false;
      commandAborted = false;
      error = false;
    }
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (master == null) return;

    final targetVel = master!.actualVelocity * _gearRatio;

    if (!_synced) {
      // Ramp to synchronized velocity
      if (_syncRamp != null && !_syncRamp!.isDone) {
        // Update ramp target if master velocity changed
        _syncRamp = VelocityRamp(
          startVelocity: axis.actualVelocity,
          targetVelocity: targetVel,
          acceleration: acceleration,
        );
        axis.actualVelocity = _syncRamp!.step(dt);
      } else {
        _synced = true;
        inGear = true;
      }
    } else {
      // Synchronized - track master velocity changes instantly
      axis.actualVelocity = targetVel;
    }

    axis.actualPosition += axis.actualVelocity * dt;
  }

  @override
  void abort() {
    super.abort();
    inGear = false;
    _synced = false;
    _syncRamp = null;
  }

  @override
  String get stExample => r'''
(* MC_GearIn - 電子ギア (マスター追従) *)
(* スレーブ速度 = マスター速度 × 比率 *)
VAR
  fbGearIn  : MC_GearIn;
  fbGearOut : MC_GearOut;
  master    : AXIS_REF;
  slave     : AXIS_REF;
  bSync     : BOOL;
  bDeSync   : BOOL;
END_VAR

fbGearIn(
  Slave            := slave,
  Master           := master,
  Execute          := bSync,
  RatioNumerator   := 2,    (* 分子 *)
  RatioDenominator := 1,    (* 分母 → 2:1 ギア = マスターの2倍速 *)
  Acceleration     := 1000.0
);

IF fbGearIn.InGear THEN
  (* 同期完了 - スレーブはマスターに追従中 *)
END_IF

(* 同期解除 *)
fbGearOut(
  Slave   := slave,
  Execute := bDeSync
);

(* ギア比の例:
   1/1  : 等速 (コンベア同期)
   2/1  : 2倍速 (アクセル)
   1/2  : 1/2倍速 (リダクション)
   -1/1 : 逆回転 (鏡像運動)

   使用例:
   - 印刷機 (版胴とフィーダーの速度同期)
   - 組み立てライン (搬送速度に合わせた溶接ヘッド)
   - 飛翔のこぎり (コンベア速度に追従しながらカット) *)''';
}
