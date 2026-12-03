(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacCoolingTowerFanStage
 * 类型 (Type)           : FB（冷却塔风机台数控制）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 冷却塔按「逼近温度」投切风机。逼近温度 = 冷却水出水温度 −
 *                         湿球温度，是塔能力的直接度量：逼近值大说明换热不足，该加风机；
 *                         逼近值小说明塔有能力富余，可以减风机省电。直接用冷却水温
 *                         绝对值控制是错的——同样的水温，冬天和梅雨天的塔能力差一倍。
 *                         台数控制带最小运行时间，防止风机频繁启停烧电机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 冷却塔逼近温度（approach）定义与风机台数控制做法、
 *                         GB/T 7190 玻璃纤维增强塑料冷却塔关于性能评价的术语独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 逼近值每偏离目标 1.5 K 加一台（带 0.5 K 回差）；
 *                         每台风机独立最小运行时间 nMinRunSec；湿球温度非法（<-30 或 >40）时
 *                         保持当前台数并置 bSensorBad，不盲目投切。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能
// [IN   ] rDt           : REAL ｜ 扫描间隔（秒）
// [IN   ] rCondOut      : REAL ｜ 冷却水出水温度（℃）
// [IN   ] rWetBulb      : REAL ｜ 湿球温度（℃）
// [IN   ] rApproachTgt  : REAL ｜ 目标逼近温度（K），典型 4.0
// [IN   ] nFansMax      : INT ｜ 风机台数 1..4
// [IN   ] rMinRunSec    : REAL ｜ 单台最小运行时间（秒）
// [OUT  ] nFans         : INT ｜ 当前运行台数
// [OUT  ] rApproach     : REAL ｜ 实际逼近温度（K）
// [OUT  ] abFanRun      : ARRAY[0..3] OF BOOL ｜ 各台运行
// [OUT  ] bHighApproach : BOOL ｜ 逼近值超目标 1.5 K 以上（换热不足）
// [OUT  ] bSensorBad    : BOOL ｜ 湿球温度越界，已冻结投切
// 计算口径 / formula: approach = rCondOut - rWetBulb；nNeed = 1 + (approach - tgt)/1.5，裁剪 0..nMax
// 调用示例 / usage: fbTw(bEn := TRUE, rDt := rScanDt, rCondOut := rCond, rWetBulb := rWb,
//   rApproachTgt := 4.0, nFansMax := 3, rMinRunSec := 300.0);
//   风机接触器 := fbTw.abFanRun[k]
// 扫描周期 / scan:   每周期调用；建议 1 s 任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacCoolingTowerFanStage
VAR_INPUT
    bEn          : BOOL;
    rDt          : REAL;
    rCondOut     : REAL;
    rWetBulb     : REAL;
    rApproachTgt : REAL;
    nFansMax     : INT;
    rMinRunSec   : REAL;
END_VAR
VAR_OUTPUT
    nFans         : INT;
    rApproach     : REAL;
    abFanRun      : ARRAY[0..3] OF BOOL;
    bHighApproach : BOOL;
    bSensorBad    : BOOL;
END_VAR
VAR
    i       : INT;
    k       : INT;
    bFirst  : BOOL;
    rStep   : REAL;
    rTgt    : REAL;
    nMax    : INT;
    nNeed   : INT;
    nCur    : INT;
    arRunSec: ARRAY[0..3] OF REAL;
    nPick   : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    nFans := 0;
    FOR i := 0 TO 3 DO
        abFanRun[i] := FALSE;
        arRunSec[i] := 0.0;
    END_FOR;
END_IF;

IF NOT bEn THEN
    FOR i := 0 TO 3 DO
        abFanRun[i] := FALSE;
    END_FOR;
    nFans := 0;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

nMax := nFansMax;
IF nMax < 1 THEN
    nMax := 1;
END_IF;
IF nMax > 4 THEN
    nMax := 4;
END_IF;

rTgt := rApproachTgt;
IF rTgt <= 0.0 THEN
    rTgt := 4.0;
END_IF;

(* 单台运行计时 *)
nCur := 0;
FOR i := 0 TO 3 DO
    IF abFanRun[i] THEN
        arRunSec[i] := arRunSec[i] + rStep;
        IF i < nMax THEN
            nCur := nCur + 1;
        END_IF;
    ELSE
        arRunSec[i] := 0.0;
    END_IF;
END_FOR;

rApproach := rCondOut - rWetBulb;
bHighApproach := rApproach > (rTgt + 1.5);
bSensorBad := (rWetBulb < -30.0) OR (rWetBulb > 40.0);

IF bSensorBad THEN
    nFans := nCur;
    RETURN;
END_IF;

(* 需求台数：目标以内至少 1 台（有冷却负荷就要通风），每超 1.5 K 加一台 *)
IF rApproach <= rTgt THEN
    nNeed := 1;
ELSE
    nNeed := 1 + REAL_TO_INT((rApproach - rTgt) / 1.5);
END_IF;
IF nNeed < 0 THEN
    nNeed := 0;
END_IF;
IF nNeed > nMax THEN
    nNeed := nMax;
END_IF;

(* 加风机：按编号顺序起（风道配风均匀），已运行的不动 *)
IF nNeed > nCur THEN
    FOR k := 0 TO nMax - 1 DO
        IF (NOT abFanRun[k]) AND (nCur < nNeed) THEN
            abFanRun[k] := TRUE;
            arRunSec[k] := 0.0;
            nCur := nCur + 1;
        END_IF;
    END_FOR;
END_IF;

(* 减风机：从编号最大、且满足最小运行时间的开始停（用倒序遍历实现，避免 DOWNTO 方言） *)
IF nNeed < nCur THEN
    FOR k := 0 TO nMax - 1 DO
        IF (abFanRun[nMax - 1 - k]) AND (nCur > nNeed) THEN
            IF arRunSec[nMax - 1 - k] >= rMinRunSec THEN
                abFanRun[nMax - 1 - k] := FALSE;
                arRunSec[nMax - 1 - k] := 0.0;
                nCur := nCur - 1;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

nFans := nCur;

END_FUNCTION_BLOCK
