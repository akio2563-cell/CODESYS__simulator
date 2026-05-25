import 'package:flutter/material.dart';
import '../widgets/st_code_view.dart';

class StReferenceScreen extends StatefulWidget {
  const StReferenceScreen({super.key});

  @override
  State<StReferenceScreen> createState() => _StReferenceScreenState();
}

class _StReferenceScreenState extends State<StReferenceScreen> {
  int _selectedCategory = 0;

  final List<({String title, String subtitle, List<_CodeEntry> entries})> _categories = [
    (
      title: 'ST 基本構文',
      subtitle: 'Structured Text の基礎',
      entries: _syntaxEntries,
    ),
    (
      title: '変数宣言',
      subtitle: 'VAR / VAR_INPUT / VAR_OUTPUT',
      entries: _varEntries,
    ),
    (
      title: 'FBの書き方',
      subtitle: 'Function Block の定義と呼び出し',
      entries: _fbEntries,
    ),
    (
      title: 'モーション起動パターン',
      subtitle: '典型的なシーケンス例',
      entries: _motionPatternEntries,
    ),
    (
      title: 'State Machine',
      subtitle: 'CASE文によるシーケンス制御',
      entries: _stateMachineEntries,
    ),
    (
      title: 'データ型・演算',
      subtitle: 'LREAL, INT, 型変換',
      entries: _dataTypeEntries,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Category list
        SizedBox(
          width: 220,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: Colors.white12)),
            ),
            child: ListView.builder(
              itemCount: _categories.length,
              itemBuilder: (ctx, i) {
                final cat = _categories[i];
                final selected = _selectedCategory == i;
                return ListTile(
                  title: Text(cat.title,
                      style: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13)),
                  subtitle: Text(cat.subtitle,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 10)),
                  selected: selected,
                  selectedTileColor: Colors.blueAccent.withOpacity(0.15),
                  onTap: () => setState(() => _selectedCategory = i),
                );
              },
            ),
          ),
        ),
        // Code content
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _categories[_selectedCategory].entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 20),
            itemBuilder: (ctx, i) {
              final entry = _categories[_selectedCategory].entries[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  if (entry.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(entry.description,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12, height: 1.5)),
                  ],
                  const SizedBox(height: 8),
                  StCodeView(code: entry.code),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CodeEntry {
  final String title;
  final String description;
  final String code;
  const _CodeEntry(this.title, this.description, this.code);
}

// ── Code entries ──────────────────────────────────────────────────────

const _syntaxEntries = [
  _CodeEntry('IF / ELSIF / ELSE / END_IF', 'PLCの基本条件分岐', r'''
(* 基本的なIF文 *)
IF bCondition THEN
  nState := 1;
ELSIF nCounter > 10 THEN
  nState := 2;
ELSE
  nState := 0;
END_IF'''),
  _CodeEntry('FOR ループ', '固定回数のループ', r'''
VAR
  i      : INT;
  nSum   : DINT := 0;
END_VAR

FOR i := 1 TO 100 BY 1 DO
  nSum := nSum + i;
END_FOR
(* nSum = 5050 *)'''),
  _CodeEntry('WHILE ループ', '条件付きループ', r'''
VAR
  nVal : INT := 1;
END_VAR

WHILE nVal < 1000 DO
  nVal := nVal * 2;
END_WHILE
(* nVal = 1024 *)'''),
  _CodeEntry('CASE 文', '多分岐 (State Machine に最適)', r'''
CASE nStep OF
  0:  (* 初期化 *)
      bInit := TRUE;
      nStep := 10;
  10: (* ホーミング待ち *)
      IF bHomed THEN
          nStep := 20;
      END_IF
  20: (* 生産中 *)
      bProducing := TRUE;
  99: (* エラー *)
      bError := TRUE;
END_CASE'''),
];

const _varEntries = [
  _CodeEntry('変数宣言の種類', '', r'''
(* ─────────────────────────────────────
   変数セクションの種類
   ───────────────────────────────────── *)

VAR          (* ローカル変数 - 外部からアクセス不可 *)
  nLocal : INT := 0;
END_VAR

VAR_INPUT    (* 入力変数 - 呼び出し元が書き込む *)
  fVelocity  : LREAL := 100.0;
  bEnable    : BOOL  := FALSE;
END_VAR

VAR_OUTPUT   (* 出力変数 - FBが書き込み、呼び出し元が読む *)
  bDone      : BOOL;
  nErrorCode : INT;
END_VAR

VAR_IN_OUT   (* 入出力 - 参照渡し (大きなデータ構造など) *)
  axis       : AXIS_REF;
END_VAR

VAR RETAIN   (* 不揮発 - 電源断でも保持 *)
  nCycleCount : DINT;
END_VAR

VAR CONSTANT (* 定数 *)
  cMaxVel    : LREAL := 500.0;
END_VAR'''),
  _CodeEntry('主要データ型', '', r'''
(* 整数型 *)
nByte  : BYTE  := 16#FF;      (* 8bit  unsigned, 16進数リテラル *)
nWord  : WORD  := 16#FFFF;    (* 16bit unsigned *)
nInt   : INT   := -32768;     (* 16bit signed   *)
nDint  : DINT  := 2147483647; (* 32bit signed   *)
nUdint : UDINT := 4294967295; (* 32bit unsigned *)

(* 浮動小数点 *)
fReal  : REAL  := 3.14;       (* 32bit float *)
fLreal : LREAL := 3.14159265358979; (* 64bit double *)

(* ブール *)
bFlag  : BOOL := TRUE;

(* 文字列 *)
sName  : STRING(80) := 'Hello PLC';

(* 時間 *)
tDelay : TIME := T#500MS;     (* 500ミリ秒 *)'''),
];

const _fbEntries = [
  _CodeEntry('Function Block の定義', 'インスタンス化して使う再利用可能なブロック', r'''
(* ファンクションブロックの定義 *)
FUNCTION_BLOCK FB_MyCounter
VAR_INPUT
  bEnable    : BOOL;
  nPreset    : INT := 10;      (* カウント上限 *)
END_VAR
VAR_OUTPUT
  bDone      : BOOL;
  nCount     : INT;
END_VAR
VAR
  bPrevEnable : BOOL;          (* エッジ検出用 *)
END_VAR

(* ─ 本体 ─ *)
IF bEnable AND NOT bPrevEnable THEN  (* 立ち上がりエッジ *)
  nCount := nCount + 1;
  IF nCount >= nPreset THEN
    bDone  := TRUE;
    nCount := 0;
  END_IF
END_IF

bPrevEnable := bEnable;
END_FUNCTION_BLOCK'''),
  _CodeEntry('Function Block の呼び出し', 'インスタンスを宣言してサイクリックコール', r'''
(* Program PLC_PRG での使用例 *)
VAR
  fbCounter1 : FB_MyCounter;   (* インスタンス宣言 *)
  fbCounter2 : FB_MyCounter;   (* 別インスタンス - 独立した状態を持つ *)
END_VAR

(* ─ サイクリックコール (毎スキャン実行) ─ *)
fbCounter1(
  bEnable := bButton1,
  nPreset := 5
);

fbCounter2(
  bEnable := bButton2,
  nPreset := 20
);

(* 出力の読み出し *)
IF fbCounter1.bDone THEN
  bAlarm1 := TRUE;
END_IF'''),
  _CodeEntry('MC FB の典型パターン', 'Execute立ち上がり → Done確認 → Execute=FALSE', r'''
(* モーションFBの標準的な使い方 *)
VAR
  fbMoveAbs : MC_MoveAbsolute;
  axis1     : AXIS_REF;
  bTrigger  : BOOL;            (* HMIボタンなど *)
  eStep     : INT := 0;
END_VAR

CASE eStep OF
  0: (* 待機 *)
      IF bTrigger THEN
          bTrigger    := FALSE;
          fbMoveAbs.Execute      := TRUE;
          fbMoveAbs.Position     := 200.0;
          fbMoveAbs.Velocity     := 100.0;
          fbMoveAbs.Acceleration := 500.0;
          fbMoveAbs.Deceleration := 500.0;
          eStep := 10;
      END_IF

  10: (* 移動中 *)
      IF fbMoveAbs.Done THEN
          fbMoveAbs.Execute := FALSE;  (* 必ず落とすこと! *)
          eStep := 0;
      ELSIF fbMoveAbs.Error THEN
          fbMoveAbs.Execute := FALSE;
          eStep := 99;
      END_IF

  99: (* エラー処理 *)
      (* リセット処理 ... *)
END_CASE

(* サイクリックコール - CASEブロックの外で毎スキャン実行 *)
fbMoveAbs(Axis := axis1);'''),
];

const _motionPatternEntries = [
  _CodeEntry('起動シーケンス (Power → Home → Motion)', '必ず Power → Home の順番', r'''
(* 標準的な軸起動シーケンス *)
VAR
  fbPower   : MC_Power;
  fbHome    : MC_Home;
  fbMoveAbs : MC_MoveAbsolute;
  axis1     : AXIS_REF;
  eStep     : INT := 0;
END_VAR

CASE eStep OF
  0: (* Step1: パワーON *)
      fbPower.Enable := TRUE;
      IF fbPower.Status THEN
          eStep := 10;
      END_IF

  10: (* Step2: ホーミング *)
      fbHome.Execute := TRUE;
      IF fbHome.Done THEN
          fbHome.Execute := FALSE;
          eStep := 20;
      END_IF

  20: (* Step3: 動作開始 *)
      fbMoveAbs.Execute      := TRUE;
      fbMoveAbs.Position     := 100.0;
      fbMoveAbs.Velocity     := 80.0;
      fbMoveAbs.Acceleration := 400.0;
      fbMoveAbs.Deceleration := 400.0;
      IF fbMoveAbs.Done THEN
          fbMoveAbs.Execute := FALSE;
          eStep := 30;
      END_IF

  30: (* 完了 *)
      bSequenceDone := TRUE;
END_CASE

(* サイクリックコール *)
fbPower(Axis := axis1);
fbHome(Axis := axis1);
fbMoveAbs(Axis := axis1);'''),
  _CodeEntry('往復動作', '2点間を繰り返す', r'''
VAR
  fbMove    : MC_MoveAbsolute;
  axis1     : AXIS_REF;
  nStep     : INT := 0;
  bRun      : BOOL;
  fPosA     : LREAL := 0.0;
  fPosB     : LREAL := 200.0;
  fVelocity : LREAL := 100.0;
END_VAR

IF bRun THEN
  CASE nStep OF
    0: (* A→B *)
        fbMove.Execute      := TRUE;
        fbMove.Position     := fPosB;
        fbMove.Velocity     := fVelocity;
        fbMove.Acceleration := 500.0;
        fbMove.Deceleration := 500.0;
        IF fbMove.Done THEN
            fbMove.Execute := FALSE;
            nStep := 10;
        END_IF
    10: (* B→A *)
        fbMove.Execute      := TRUE;
        fbMove.Position     := fPosA;
        fbMove.Velocity     := fVelocity;
        fbMove.Acceleration := 500.0;
        fbMove.Deceleration := 500.0;
        IF fbMove.Done THEN
            fbMove.Execute := FALSE;
            nStep := 0;  (* 繰り返し *)
        END_IF
  END_CASE
END_IF

fbMove(Axis := axis1);'''),
  _CodeEntry('JOG制御 (ボタン押し続けで移動)', '', r'''
VAR
  fbMoveVel : MC_MoveVelocity;
  fbStop    : MC_Stop;
  axis1     : AXIS_REF;
  bJogPlus  : BOOL;    (* + 方向ボタン *)
  bJogMinus : BOOL;    (* - 方向ボタン *)
  bPrevJogPlus  : BOOL;
  bPrevJogMinus : BOOL;
END_VAR

(* +ボタン押下開始 *)
IF bJogPlus AND NOT bPrevJogPlus THEN
  fbMoveVel.Velocity     := 50.0;
  fbMoveVel.Acceleration := 500.0;
  fbMoveVel.Direction    := MC_Positive_Direction;
  fbMoveVel.Execute      := TRUE;
END_IF

(* -ボタン押下開始 *)
IF bJogMinus AND NOT bPrevJogMinus THEN
  fbMoveVel.Velocity     := 50.0;
  fbMoveVel.Acceleration := 500.0;
  fbMoveVel.Direction    := MC_Negative_Direction;
  fbMoveVel.Execute      := TRUE;
END_IF

(* どちらかのボタンが離れたら停止 *)
IF NOT bJogPlus AND NOT bJogMinus THEN
  fbMoveVel.Execute := FALSE;
  IF fbMoveVel.InVelocity OR fbMoveVel.Active THEN
    fbStop.Execute      := TRUE;
    fbStop.Deceleration := 500.0;
  END_IF
END_IF

IF fbStop.Done THEN
  fbStop.Execute := FALSE;
END_IF

bPrevJogPlus  := bJogPlus;
bPrevJogMinus := bJogMinus;

fbMoveVel(Axis := axis1);
fbStop(Axis := axis1);'''),
];

const _stateMachineEntries = [
  _CodeEntry('State Machine の基本構造', 'INT型ステップ変数 + CASE文', r'''
(* State Machine 設計パターン *)
(* ステップ番号の採番規則:
     0     = 初期/待機
     10,20 = 通常シーケンス (10刻み)
     99    = エラー
     100   = 完了 *)

TYPE E_Step :
(
  IDLE    := 0,
  HOMING  := 10,
  RUNNING := 20,
  ERROR   := 99,
  DONE    := 100
);
END_TYPE

VAR
  eStep    : E_Step := E_Step.IDLE;
  tTimeout : TON;    (* タイムアウト監視 *)
END_VAR

CASE eStep OF

  E_Step.IDLE:
      tTimeout(IN := FALSE);   (* タイマーリセット *)
      IF bStart THEN
          eStep := E_Step.HOMING;
      END_IF

  E_Step.HOMING:
      tTimeout(IN := TRUE, PT := T#30S);  (* 30秒タイムアウト *)
      fbHome.Execute := TRUE;
      IF fbHome.Done THEN
          fbHome.Execute := FALSE;
          eStep := E_Step.RUNNING;
      ELSIF fbHome.Error OR tTimeout.Q THEN
          eStep := E_Step.ERROR;
      END_IF

  E_Step.RUNNING:
      (* 生産ロジック ... *)
      IF bStop THEN
          eStep := E_Step.DONE;
      END_IF

  E_Step.ERROR:
      bErrorActive := TRUE;
      IF bReset THEN
          bErrorActive := FALSE;
          eStep := E_Step.IDLE;
      END_IF

  E_Step.DONE:
      bDone := TRUE;

END_CASE'''),
  _CodeEntry('TON タイマー', '時間待ち制御', r'''
VAR
  tDelay   : TON;     (* On-delay timer *)
  tPulse   : TP;      (* Pulse timer *)
  tOff     : TOF;     (* Off-delay timer *)
END_VAR

(* TON: Enable→TRUE から PT秒後に Q→TRUE *)
tDelay(
  IN := bTrigger,
  PT := T#2S500MS   (* 2.5秒待ち *)
);
IF tDelay.Q THEN
  (* 2.5秒経過後の処理 *)
END_IF

(* TP: 立ち上がりエッジで PT秒のパルス出力 *)
tPulse(IN := bStart, PT := T#500MS);
bOutput := tPulse.Q;  (* 0.5秒間TRUE *)

(* ET: 経過時間の取得 *)
fElapsed := DINT_TO_LREAL(TIME_TO_DINT(tDelay.ET)) / 1000.0;
(* → fElapsed は秒単位の経過時間 *)'''),
];

const _dataTypeEntries = [
  _CodeEntry('型変換', '暗黙の型変換は危険 - 明示的に変換する', r'''
VAR
  nInt    : INT   := 42;
  nDint   : DINT;
  fReal   : REAL;
  fLreal  : LREAL;
  nBack   : INT;
END_VAR

(* 明示的型変換 (安全) *)
nDint  := INT_TO_DINT(nInt);     (* 拡張変換 - 安全 *)
fReal  := DINT_TO_REAL(nDint);   (* 整数→浮動小数 *)
fLreal := REAL_TO_LREAL(fReal);  (* 精度向上 *)
nBack  := REAL_TO_INT(fReal);    (* 小数点以下切り捨て *)

(* 演算での注意 *)
fLreal := 1.0 / 3.0;   (* LREAL除算 → 0.3333... *)
nInt   := 1 / 3;        (* INT除算  → 0 (切り捨て!) *)

(* 位置計算例 *)
fPositionMm := INT_TO_LREAL(nEncoderCounts) * 0.001;
(* エンコーダーカウント → mm変換 *)'''),
  _CodeEntry('演算子と数学関数', '', r'''
(* 算術演算子 *)
fResult := 10.0 + 3.0;    (* 加算 → 13.0 *)
fResult := 10.0 - 3.0;    (* 減算 → 7.0  *)
fResult := 10.0 * 3.0;    (* 乗算 → 30.0 *)
fResult := 10.0 / 3.0;    (* 除算 → 3.333 *)
nMod    := 10 MOD 3;      (* 剰余 → 1    *)
fPow    := EXPT(2.0, 10.0); (* 2^10 = 1024 *)

(* 数学関数 *)
fSin  := SIN(fAngle_rad);     (* sin(ラジアン) *)
fCos  := COS(fAngle_rad);
fSqrt := SQRT(fValue);
fAbs  := ABS(fValue);         (* 絶対値 *)
fMax  := MAX(fA, fB);         (* 最大値 *)
fMin  := MIN(fA, fB);

(* 角度変換 *)
fRad := fDeg * 3.14159265 / 180.0;
fDeg := fRad * 180.0 / 3.14159265;

(* 比較演算子 *)
bEqual    := (fA = fB);
bNotEqual := (fA <> fB);
bGreater  := (fA > fB);
bLessEq   := (fA <= fB);

(* 論理演算子 *)
bResult := bA AND bB;
bResult := bA OR bB;
bResult := NOT bA;
bResult := bA XOR bB;'''),
];
