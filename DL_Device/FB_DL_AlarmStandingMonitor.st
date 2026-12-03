(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmStandingMonitor
 * 类型 (Type)           : FB（常驻报警监视）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 常驻报警（standing alarm）识别。指「一直亮着、谁都不再理会」的
 *                         那条报警——通常是设计缺陷、未接传感器或阈值配错。它不产生
 *                         洪水，却持续污染画面并训练操作员忽略报警栏。本件为每条报警
 *                         累计连续存在时长，超过阈值即标记为常驻，并给出最长常驻者，
 *                         直接指向「该修的那一条」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §11 关于 standing /
 *                         stale alarm 的治理要求与 ISA-18.2 指标定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 8 路报警；连续存在时长在报警消失时归零；rStandingSec ≤0 时
 *                         取默认 3600 s。nWorstIdx 为当前累计时长最大的通道（无报警为 -1）。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] abAlarm      : ARRAY[0..7] OF BOOL ｜ 各路报警状态
// [IN   ] rStandingSec : REAL ｜ 常驻判定时长（秒），默认 3600
// [IN   ] bResetDur    : BOOL ｜ 上升沿清零全部累计时长
// [OUT  ] arDurSec     : ARRAY[0..7] OF REAL ｜ 各路连续存在时长
// [OUT  ] abStanding   : ARRAY[0..7] OF BOOL ｜ 常驻标记
// [OUT  ] nStanding    : INT ｜ 常驻报警条数
// [OUT  ] nWorstIdx    : INT ｜ 时长最长的通道号，-1 表示无
// [OUT  ] rWorstSec    : REAL ｜ 最长连续时长
// 计算口径 / formula: 报出则 dur += rDt，消失则 dur := 0；standing = dur ≥ rStandingSec
// 调用示例 / usage: fbSt(bEn := TRUE, rDt := rScanDt, abAlarm := abAlm, rStandingSec := 3600.0);
//   IF fbSt.nStanding > 0 THEN 交班报表列「常驻报警 fbSt.nWorstIdx」END_IF
// 扫描周期 / scan:   每周期调用；时长精度等于任务周期，1 s 任务足够
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmStandingMonitor
VAR_INPUT
    bEn          : BOOL;
    rDt          : REAL;
    abAlarm      : ARRAY[0..7] OF BOOL;
    rStandingSec : REAL;
    bResetDur    : BOOL;
END_VAR
VAR_OUTPUT
    arDurSec   : ARRAY[0..7] OF REAL;
    abStanding : ARRAY[0..7] OF BOOL;
    nStanding  : INT;
    nWorstIdx  : INT;
    rWorstSec  : REAL;
END_VAR
VAR
    i        : INT;
    bFirst   : BOOL;
    bPrevRst : BOOL;
    rStep    : REAL;
    rThr     : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevRst := bResetDur;
    nWorstIdx := -1;
    rWorstSec := 0.0;
    nStanding := 0;
    FOR i := 0 TO 7 DO
        arDurSec[i] := 0.0;
        abStanding[i] := FALSE;
    END_FOR;
END_IF;

IF bResetDur AND NOT bPrevRst THEN
    FOR i := 0 TO 7 DO
        arDurSec[i] := 0.0;
        abStanding[i] := FALSE;
    END_FOR;
END_IF;
bPrevRst := bResetDur;

IF NOT bEn THEN
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rThr := rStandingSec;
IF rThr <= 0.0 THEN
    rThr := 3600.0;
END_IF;

nStanding := 0;
nWorstIdx := -1;
rWorstSec := 0.0;

FOR i := 0 TO 7 DO
    IF abAlarm[i] THEN
        arDurSec[i] := arDurSec[i] + rStep;
        IF arDurSec[i] > 864000.0 THEN
            arDurSec[i] := 864000.0;           (* 10 天饱和，避免长跑失真 *)
        END_IF;
        IF arDurSec[i] >= rThr THEN
            abStanding[i] := TRUE;
            nStanding := nStanding + 1;
        END_IF;
        IF arDurSec[i] > rWorstSec THEN
            rWorstSec := arDurSec[i];
            nWorstIdx := i;
        END_IF;
    ELSE
        arDurSec[i] := 0.0;
        abStanding[i] := FALSE;
    END_IF;
END_FOR;

END_FUNCTION_BLOCK
