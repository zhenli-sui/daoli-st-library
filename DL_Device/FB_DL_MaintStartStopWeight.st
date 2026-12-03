(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintStartStopWeight
 * 类型 (Type)           : FB（启停严酷度加权计数）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 简单累加启停次数低估了损害：一次「停 3 秒又启动」与「停机
 *                         一夜后冷启动」对电机、接触器、轴承的热循环冲击差一个数量级。
 *                         本件把每次启动按「前一次停机时长」分档赋权（1/3/6/10），
 *                         给出加权启动数，并与运行小时合成等效运行小时，供维护
 *                         间隔与寿命评估使用。
 *                         现场价值：变频器与接触器的寿命指标都按「启停次数 + 负载」
 *                         算，权重口径统一后，不同产线的维护计划才可比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60947-4-1（接触器/电动机
 *                         起动器使用类别与操作频度）与 ISO 14224 关于「按事件严重度
 *                         加权计数」的原则独立实现；分档阈值为工程经验值，已注明。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         用 rDt 积分计时，不依赖系统时钟。
 * 接口约定 (Contract)   : 以 bRunning 上升沿计一次启动；停机时长在运行期间冻结为
 *                         上次停机值。bReset 清零全部计数（换件后必须清零）。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL ｜ 使能
// [IN   ] bReset   : BOOL ｜ 清零计数（换件 / 大修后）
// [IN   ] bRunning : BOOL ｜ 设备运行中
// [IN   ] rDt      : REAL ｜ 扫描间隔（秒），必须 >0
// [OUT  ] nStartCount     : INT ｜ 启动次数（未加权）
// [OUT  ] nWeightedStarts : INT ｜ 加权启动次数
// [OUT  ] rRunHours       : REAL ｜ 累计运行小时
// [OUT  ] rEquivHours     : REAL ｜ 等效运行小时 = 运行小时 + 0.5×加权启动数
// [OUT  ] nLastStopClass  : INT ｜ 上次停机档位 1 短时 / 3 中时 / 6 长时 / 10 冷态
// [OUT  ] bStartPulse     : BOOL ｜ 本周期发生启动（单周期脉冲）
// 计算口径 / formula: 停机 <60 s→1；<600 s→3；<3600 s→6；否则 10；等效小时按 0.5 h/加权点
// 调用示例 / usage: fbSs(bEn := TRUE, bReset := bReplaced, bRunning := bMotorRun, rDt := rScanDt);
//   IF fbSs.bStartPulse THEN 记一次启动事件，按 fbSs.nLastStopClass 标严酷度 END_IF
// 扫描周期 / scan:    每周期调用（建议 100 ms 级），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintStartStopWeight
VAR_INPUT
    bEn      : BOOL;
    bReset   : BOOL;
    bRunning : BOOL;
    rDt      : REAL;
END_VAR
VAR_OUTPUT
    nStartCount     : INT;
    nWeightedStarts : INT;
    rRunHours       : REAL;
    rEquivHours     : REAL;
    nLastStopClass  : INT;
    bStartPulse     : BOOL;
END_VAR
VAR
    bFirst     : BOOL;
    bPrevRun   : BOOL;
    rStep      : REAL;
    rStopSec   : REAL;
    rRunSec    : REAL;
    nW         : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    nStartCount := 0;
    nWeightedStarts := 0;
    rRunHours := 0.0;
    rEquivHours := 0.0;
    nLastStopClass := 1;
    bStartPulse := FALSE;
    bPrevRun := FALSE;
    rStopSec := 0.0;
    rRunSec := 0.0;
END_IF;

IF bReset THEN
    nStartCount := 0;
    nWeightedStarts := 0;
    rRunHours := 0.0;
    rEquivHours := 0.0;
    nLastStopClass := 1;
    bStartPulse := FALSE;
    bPrevRun := bRunning;
    rStopSec := 0.0;
    rRunSec := 0.0;
    RETURN;
END_IF;

bStartPulse := FALSE;

IF NOT bEn THEN
    bPrevRun := bRunning;
    RETURN;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;

IF bRunning THEN
    rRunSec := rRunSec + rStep;
END_IF;

(* 启动上升沿：按前段停机时长分档 *)
IF bRunning AND NOT bPrevRun THEN
    nStartCount := nStartCount + 1;
    bStartPulse := TRUE;

    IF rStopSec < 60.0 THEN
        nW := 1;                               (* 短时循环：热态重启 *)
    ELSIF rStopSec < 600.0 THEN
        nW := 3;
    ELSIF rStopSec < 3600.0 THEN
        nW := 6;
    ELSE
        nW := 10;                              (* 冷态启动：热循环冲击最大 *)
    END_IF;

    nLastStopClass := nW;
    nWeightedStarts := nWeightedStarts + nW;
    rStopSec := 0.0;
END_IF;

(* 停机计时与运行计时分离，避免运行期累加停机 *)
IF NOT bRunning THEN
    rStopSec := rStopSec + rStep;
END_IF;

rRunHours := rRunSec / 3600.0;
rEquivHours := rRunHours + (INT_TO_REAL(nWeightedStarts) * 0.5);

bPrevRun := bRunning;

END_FUNCTION_BLOCK
