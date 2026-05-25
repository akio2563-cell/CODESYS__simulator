// MC_CamIn - Electronic cam synchronization
//
// Slave position = CamTable.interpolate(masterPos * MasterScaling + MasterOffset)
//                 * SlaveScaling + SlaveOffset
//
// The slave follows a cam profile keyed to master position (not time).
// Used in: packaging machines, printing presses, pick-and-place systems.
//
// Key difference from MC_GearIn:
//   GearIn:  slave velocity is proportional to master velocity (linear)
//   CamIn:   slave position follows an arbitrary curve vs. master position

import '../axis_model.dart';
import '../cam_table.dart';
import 'motion_fb_base.dart';
import '../../simulation/motion_profile.dart';

class MC_CamIn extends MotionFB {
  AxisModel? master;
  CamTable? camTable;

  double masterOffset = 0.0;   // Phase shift on master position
  double slaveOffset = 0.0;    // Offset added to slave output
  double masterScaling = 1.0;  // Scale master position
  double slaveScaling = 1.0;   // Scale slave output
  double syncAcceleration = 500.0; // Acceleration for initial latch-on

  bool inSync = false; // Slave is following cam profile

  bool _synced = false;
  MotionProfile? _latchProfile; // Profile to reach initial cam position
  double _latchElapsed = 0.0;

  @override
  String get fbName => 'MC_CamIn';

  @override
  void onUpdate(AxisModel axis, double dt) {
    if (axis.hasError) { setError(axis.errorId); return; }
    if (master == null || camTable == null) return;

    if (risingEdge) {
      if (!axis.isPowered) { setError(0x4001); return; }

      axis.abortCurrentCommand();

      // Calculate where the slave should be right now according to the cam
      final targetSlavePos = _computeSlavePos(master!.actualPosition);

      // If slave is already close enough, snap to cam immediately
      if ((axis.actualPosition - targetSlavePos).abs() < 1.0) {
        _synced = true;
        _latchProfile = null;
      } else {
        // Move slave to initial cam position first (latch-on phase)
        _latchProfile = MotionProfile(
          startPos: axis.actualPosition,
          targetPos: targetSlavePos,
          peakVelocity: syncAcceleration * 0.5,
          acceleration: syncAcceleration,
          deceleration: syncAcceleration,
        );
        _latchElapsed = 0.0;
        _synced = false;
      }

      axis.state = AxisState.synchronizedMotion;
      axis.activeFb = this;
      axis.setMotionHandler(_handleMotion);

      busy = true;
      active = true;
      inSync = false;
      done = false;
      commandAborted = false;
      error = false;
    }
  }

  double _computeSlavePos(double masterPos) {
    final scaledMaster = masterPos * masterScaling + masterOffset;
    return camTable!.interpolate(scaledMaster) * slaveScaling + slaveOffset;
  }

  void _handleMotion(AxisModel axis, double dt) {
    if (master == null || camTable == null) return;

    if (!_synced && _latchProfile != null) {
      // Latch-on phase: move to initial cam position
      _latchElapsed += dt;
      final s = _latchProfile!.at(_latchElapsed);
      axis.actualPosition = s.position;
      axis.actualVelocity = s.velocity;

      if (_latchElapsed >= _latchProfile!.totalTime) {
        _synced = true;
        _latchProfile = null;
        inSync = true;
      }
    } else {
      // Synchronized: directly follow cam profile
      _synced = true;
      inSync = true;
      final newPos = _computeSlavePos(master!.actualPosition);
      axis.actualVelocity = (newPos - axis.actualPosition) / dt;
      axis.actualPosition = newPos;
    }
  }

  @override
  void abort() {
    super.abort();
    inSync = false;
    _synced = false;
    _latchProfile = null;
  }

  @override
  String get stExample => r'''
(* MC_CamIn - 電子カム同期 *)
(* スレーブ位置 = カムテーブル(マスター位置) *)
VAR
  fbCamSelect : MC_CamTableSelect;
  fbCamIn     : MC_CamIn;
  fbCamOut    : MC_CamOut;
  master      : AXIS_REF;
  slave       : AXIS_REF;
  camTable    : CAM_TABLE_REF;
  bSelectDone : BOOL;
  bSync       : BOOL;
END_VAR

(* Step 1: カムテーブルを選択・準備 *)
fbCamSelect(
  Slave       := slave,
  Master      := master,
  CamTable    := camTable,   (* カムデータへの参照 *)
  Execute     := TRUE,
  Periodic    := TRUE        (* 360°周期繰り返し *)
);
bSelectDone := fbCamSelect.Done;

(* Step 2: カム同期開始 *)
IF bSelectDone THEN
  fbCamIn(
    Slave           := slave,
    Master          := master,
    Execute         := bSync,
    MasterOffset    := 0.0,    (* 位相シフト [°] *)
    SlaveOffset     := 0.0,    (* ゼロ点オフセット *)
    MasterScaling   := 1.0,    (* マスタースケール *)
    SlaveScaling    := 1.0,    (* スレーブスケール *)
    StartMode       := ABSOLUTE_START
  );
END_IF

IF fbCamIn.InSync THEN
  (* カム同期完了 - 生産動作中 *)
END_IF

(* MC_GearIn vs MC_CamIn:
   GearIn: 速度比が一定 (線形)
             → コンベア同期、巻取り制御
   CamIn:  任意の位置プロファイルに追従
             → 包装機のシール動作、印刷機の見当合わせ
             → 加速→定速→減速を1回転で実現 *)''';
}
