(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacChillerStageSeq
 * 类型 (Type)           : FB（冷机台数序列控制）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 冷冻站冷机加减载。核心不是「负荷高就开机」，而是加/减载必须
 *                         受最小运行时间与最小停机时间约束：冷机压缩机刚停就起，油温与
 *                         压差没建立，轻则跳保护、重则损坏。本件按单机负荷率决定需要
 *                         几台在跑，并用每台自己的计时器把关启停，附带 5% 回差避免
 *                         在台数边界来回投切。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 冷冻站台数控制与压缩机最小运行/停机时间要求、
 *                         GB 50736 民用建筑供暖通风与空气调节设计规范关于冷源台数调节
 *                         的原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         4 台定长数组，计时用 rDt 积分，无系统时钟依赖。
 * 接口约定 (Contract)   : rLoadPct 为全站负荷率（0..100）。加机条件 rLoad > per×nStage+5，
 *                         减机条件 rLoad < per×(nStage-1)-5（per = 100/nMaxStage）。
 *                         到条件但无满足最小时间的机组时置 bBlocked 并保持台数不变。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能；FALSE 时全部停机命令
// [IN   ] rDt         : REAL ｜ 扫描间隔（秒）
// [IN   ] rLoadPct    : REAL ｜ 全站负荷率 0..100
// [IN   ] nMaxStage   : INT ｜ 可用冷机台数 1..4
// [IN   ] rMinOnSec   : REAL ｜ 最小运行时间（秒），典型 600
// [IN   ] rMinOffSec  : REAL ｜ 最小停机时间（秒），典型 900
// [IN   ] abFault     : ARRAY[0..3] OF BOOL ｜ 各台故障/禁投
// [OUT  ] abRun       : ARRAY[0..3] OF BOOL ｜ 各台运行命令
// [OUT  ] nStage      : INT ｜ 当前运行台数
// [OUT  ] bStageUp    : BOOL ｜ 本周期加机（脉冲）
// [OUT  ] bStageDown  : BOOL ｜ 本周期减机（脉冲）
// [OUT  ] bBlocked    : BOOL ｜ 有加/减需求被最小时间挡住
// [OUT  ] arRunSec    : ARRAY[0..3] OF REAL ｜ 各台已运行时长
// [OUT  ] arStopSec   : ARRAY[0..3] OF REAL ｜ 各台已停机时长
// 计算口径 / formula: per = 100/nMax；加机上限 per×nStage+5，减机下限 per×(nStage-1)-5
// 调用示例 / usage: fbCh(bEn := TRUE, rDt := rScanDt, rLoadPct := rLoad, nMaxStage := 4,
//   rMinOnSec := 600.0, rMinOffSec := 900.0, abFault := abChFault);
//   FOR k := 0 TO 3 DO 冷机启停输出 := fbCh.abRun[k] END_FOR
// 扫描周期 / scan:   每周期调用；建议 500 ms~1 s 任务，计时精度即任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacChillerStageSeq
VAR_INPUT
    bEn        : BOOL;
    rDt        : REAL;
    rLoadPct   : REAL;
    nMaxStage  : INT;
    rMinOnSec  : REAL;
    rMinOffSec : REAL;
    abFault    : ARRAY[0..3] OF BOOL;
END_VAR
VAR_OUTPUT
    abRun     : ARRAY[0..3] OF BOOL;
    nStage    : INT;
    bStageUp  : BOOL;
    bStageDown: BOOL;
    bBlocked  : BOOL;
    arRunSec  : ARRAY[0..3] OF REAL;
    arStopSec : ARRAY[0..3] OF REAL;
END_VAR
VAR
    i        : INT;
    k        : INT;
    bFirst   : BOOL;
    rStep    : REAL;
    rPer     : REAL;
    rUpLim   : REAL;
    rDnLim   : REAL;
    nMax     : INT;
    bUp      : BOOL;
    bDn      : BOOL;
    nPick    : INT;
    bFound   : BOOL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    nStage := 0;
    FOR i := 0 TO 3 DO
        abRun[i] := FALSE;
        arRunSec[i] := 0.0;
        arStopSec[i] := 0.0;
    END_FOR;
END_IF;

bStageUp := FALSE;
bStageDown := FALSE;
bBlocked := FALSE;

IF NOT bEn THEN
    FOR i := 0 TO 3 DO
        abRun[i] := FALSE;
    END_FOR;
    nStage := 0;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

nMax := nMaxStage;
IF nMax < 1 THEN
    nMax := 1;
END_IF;
IF nMax > 4 THEN
    nMax := 4;
END_IF;

(* 单机计时：由于故障禁投的机器按停机处理，不累计运行时间 *)
FOR i := 0 TO 3 DO
    IF abRun[i] AND (NOT abFault[i]) THEN
        arRunSec[i] := arRunSec[i] + rStep;
        arStopSec[i] := 0.0;
    ELSE
        abRun[i] := abRun[i] AND (NOT abFault[i]);
        arStopSec[i] := arStopSec[i] + rStep;
        IF arRunSec[i] > 0.0 THEN
            arRunSec[i] := 0.0;
        END_IF;
    END_IF;
END_FOR;

(* 统计在跑台数（只数未故障的） *)
nStage := 0;
FOR i := 0 TO nMax - 1 DO
    IF abRun[i] THEN
        nStage := nStage + 1;
    END_IF;
END_FOR;

(* 投切判据（带回差） *)
rPer := 100.0 / DINT_TO_REAL(INT_TO_DINT(nMax));
rUpLim := rPer * DINT_TO_REAL(INT_TO_DINT(nStage)) + 5.0;
rDnLim := rPer * DINT_TO_REAL(INT_TO_DINT(nStage - 1)) - 5.0;

bUp := (rLoadPct > rUpLim) AND (nStage < nMax);
bDn := (rLoadPct < rDnLim) AND (nStage > 0);

(* 加机：挑停机最久且已满足最小停机时间的一台 *)
IF bUp THEN
    nPick := -1;
    bFound := FALSE;
    FOR k := 0 TO nMax - 1 DO
        IF (NOT abRun[k]) AND (NOT abFault[k]) AND (arStopSec[k] >= rMinOffSec) THEN
            IF (NOT bFound) OR (arStopSec[k] > arStopSec[nPick]) THEN
                nPick := k;
                bFound := TRUE;
            END_IF;
        END_IF;
    END_FOR;
    IF bFound THEN
        abRun[nPick] := TRUE;
        arRunSec[nPick] := 0.0;
        arStopSec[nPick] := 0.0;
        nStage := nStage + 1;
        bStageUp := TRUE;
    ELSE
        bBlocked := TRUE;
    END_IF;
END_IF;

(* 减机：挑运行最久且已满足最小运行时间的一台 *)
IF bDn AND (NOT bStageUp) THEN
    nPick := -1;
    bFound := FALSE;
    FOR k := 0 TO nMax - 1 DO
        IF abRun[k] AND (arRunSec[k] >= rMinOnSec) THEN
            IF (NOT bFound) OR (arRunSec[k] > arRunSec[nPick]) THEN
                nPick := k;
                bFound := TRUE;
            END_IF;
        END_IF;
    END_FOR;
    IF bFound THEN
        abRun[nPick] := FALSE;
        arRunSec[nPick] := 0.0;
        arStopSec[nPick] := 0.0;
        nStage := nStage - 1;
        bStageDown := TRUE;
    ELSE
        bBlocked := TRUE;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
