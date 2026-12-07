(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacFreezeProtection
 * 类型 (Type)           : FB（盘管防冻分级保护）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 空调箱/新风机组盘管的防冻保护。冻裂是冬季最常见的空调事故，
 *                         且一旦冻裂，修复要停整个区域。保护必须分级并与运行状态联动：
 *                         一级预警（低温）先关新风、开热水阀、停风机；二级（接近冰点）
 *                         直接跳机并锁存，必须人工现场确认后才能复位——自动复位会在
 *                         传感器尚未恢复时反复启停，把盘管冻实。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50736 关于空调水系统防冻与
 *                         新风机组低温保护的要求、ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于盘管冻结保护（freeze stat）分级动作的做法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 状态 0 正常 / 1 预警 / 2 跳机锁存。进入 2 后仅当温度回升到
 *                         rWarnC + rResetHyst 且 bResetReq 上升沿才复位；否则一直锁存。
 *                         无任何自动复位路径，这是有意的安全设计。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能；FALSE 时保持锁存状态（不得借失能旁路保护）
// [IN   ] rWaterTemp: REAL ｜ 盘管水温或回风温度（℃）
// [IN   ] rWarnC    : REAL ｜ 预警温度（℃），典型 5.0
// [IN   ] rTripC    : REAL ｜ 跳机温度（℃），典型 2.0
// [IN   ] rResetHyst: REAL ｜ 复位所需的回升裕度（K），典型 3.0
// [IN   ] bResetReq : BOOL ｜ 人工复位（上升沿）
// [OUT  ] nState    : INT ｜ 0 正常 / 1 预警 / 2 跳机锁存
// [OUT  ] bWarn     : BOOL ｜ 预警动作（关新风/开热水阀/停风机）
// [OUT  ] bTrip     : BOOL ｜ 跳机
// [OUT  ] bLatched  : BOOL ｜ 处于锁存等待复位
// [OUT  ] bResetOk  : BOOL ｜ 本周期复位成功（脉冲）
// [OUT  ] bSensorBad: BOOL ｜ 温度读数越界（<-40 或 >150），按预警处理
// 计算口径 / formula: T ≤ trip → 2 锁存；T ≤ warn → 1；锁存复位需 T ≥ warn+hyst 且有复位沿
// 调用示例 / usage: fbFz(bEn := TRUE, rWaterTemp := rCoilT, rWarnC := 5.0, rTripC := 2.0,
//   rResetHyst := 3.0, bResetReq := bFreezeResetBtn);
//   IF fbFz.bTrip THEN 停风机/关新风/开热水阀 END_IF
// 扫描周期 / scan:   每周期调用；防冻保护应放在最快的任务里（≤200 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacFreezeProtection
VAR_INPUT
    bEn        : BOOL;
    rWaterTemp : REAL;
    rWarnC     : REAL;
    rTripC     : REAL;
    rResetHyst : REAL;
    bResetReq  : BOOL;
END_VAR
VAR_OUTPUT
    nState    : INT;
    bWarn     : BOOL;
    bTrip     : BOOL;
    bLatched  : BOOL;
    bResetOk  : BOOL;
    bSensorBad: BOOL;
END_VAR
VAR
    bFirst  : BOOL;
    bPrevRst: BOOL;
    rWarn   : REAL;
    rTrip   : REAL;
    rHyst   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevRst := bResetReq;
    nState := 0;
    bWarn := FALSE;
    bTrip := FALSE;
    bLatched := FALSE;
    bResetOk := FALSE;
    bSensorBad := FALSE;
END_IF;

bResetOk := FALSE;

rWarn := rWarnC;
IF rWarn <= -40.0 THEN
    rWarn := 5.0;
END_IF;
rTrip := rTripC;
IF rTrip <= -40.0 THEN
    rTrip := 2.0;
END_IF;
IF rTrip >= rWarn THEN
    rTrip := rWarn - 1.0;                      (* 保证两级有先后 *)
END_IF;
rHyst := rResetHyst;
IF rHyst < 0.5 THEN
    rHyst := 0.5;
END_IF;

bSensorBad := (rWaterTemp < -40.0) OR (rWaterTemp > 150.0);

(* 锁存优先：已跳机时只看复位条件 *)
IF nState = 2 THEN
    bTrip := TRUE;
    bWarn := TRUE;
    bLatched := TRUE;

    IF bResetReq AND (NOT bPrevRst) THEN
        IF (NOT bSensorBad) AND (rWaterTemp >= (rWarn + rHyst)) THEN
            nState := 0;
            bTrip := FALSE;
            bWarn := FALSE;
            bLatched := FALSE;
            bResetOk := TRUE;
        END_IF;
    END_IF;

    bPrevRst := bResetReq;
    RETURN;
END_IF;

(* 正常/预警判定 *)
IF bSensorBad OR (rWaterTemp <= rTrip) THEN
    nState := 2;
    bTrip := TRUE;
    bWarn := TRUE;
    bLatched := TRUE;
ELSIF rWaterTemp <= rWarn THEN
    nState := 1;
    bTrip := FALSE;
    bWarn := TRUE;
    bLatched := FALSE;
ELSE
    nState := 0;
    bTrip := FALSE;
    bWarn := FALSE;
    bLatched := FALSE;
END_IF;

bPrevRst := bResetReq;

END_FUNCTION_BLOCK
