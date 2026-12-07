(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TextileNonwovenBondingSeq
 * 类型 (Type)           : FB（热粘合工序状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（无纺）
 * 功能 (Function)       : 无纺热粘合（热风/热轧）工序顺序控制：升温→保温→粘合→冷却→完成。
 *                         粘合阶段必须"温度入带 + 驻留时间到"双条件同时满足才允许出料，
 *                         只看温度会在升温途中提前放行（纤网未熔结，强力不足）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据无纺热粘合工序（预热-粘合-冷却）工艺
 *                         与双条件放行惯例；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；时间按扫描周期累加，不用 TON。
 * 接口约定 (Contract)   : 每扫描周期调用；rScanMs 为实际扫描周期 ms，驻留时间按此累加。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart      : BOOL ｜ 启动
// [IN   ] bStop       : BOOL ｜ 停止（任意态回空闲）
// [IN   ] rTempC      : REAL ｜ 实测温度 ℃
// [IN   ] rSpC        : REAL ｜ 设定温度 ℃
// [IN   ] rTolC       : REAL ｜ 温度容差 ℃
// [IN   ] rDwellNeedS : REAL ｜ 粘合驻留需求 s
// [IN   ] rCoolNeedS  : REAL ｜ 冷却需求 s
// [IN   ] rScanMs     : REAL ｜ 扫描周期 ms
// [OUT  ] bHeater     : BOOL ｜ 加热输出
// [OUT  ] bNipRoll    : BOOL ｜ 轧辊/风机输出
// [OUT  ] nState      : INT  ｜ 0 空闲 10 升温 20 粘合 30 冷却 40 完成 90 故障
// [OUT  ] rDwellS     : REAL ｜ 已驻留 s
// [OUT  ] bDone       : BOOL ｜ 完成
// [OUT  ] bFault      : BOOL ｜ 超时故障
// [RET  ] 无
// 计算口径 / formula: 温度入带判 |T−Sp|≤Tol；驻留按 dt 累加；超时上限 = 需求×3+60 s
// 调用示例 / usage:
//   fbBond(bStart := TRUE, bStop := FALSE, rTempC := 168.0, rSpC := 170.0,
//   rTolC := 5.0, rDwellNeedS := 8.0, rCoolNeedS := 6.0, rScanMs := 100.0);
// 扫描周期 / scan:  100 ms 周期；驻留按 rScanMs 累加，与实际周期无关
// 运行环境 / env:   IEC 61131-3 标准 ST；CASE 带 ELSE 兜底，异常态回故障不卡死
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TextileNonwovenBondingSeq
VAR_INPUT
    bStart      : BOOL;    // 启动 / Start
    bStop       : BOOL;    // 停止 / Stop
    rTempC      : REAL;    // 实测温度 [C] / Measured temperature [C]
    rSpC        : REAL;    // 设定温度 [C] / Setpoint [C]
    rTolC       : REAL;    // 容差 [K] / Tolerance [K]
    rDwellNeedS : REAL;    // 驻留需求 [s] / Required dwell [s]
    rCoolNeedS  : REAL;    // 冷却需求 [s] / Required cooling [s]
    rScanMs     : REAL;    // 扫描周期 [ms] / Scan cycle [ms]
END_VAR
VAR_OUTPUT
    bHeater     : BOOL;    // 加热 / Heater
    bNipRoll    : BOOL;    // 轧辊风机 / Nip and fan
    nState      : INT;     // 状态 / State
    rDwellS     : REAL;    // 已驻留 [s] / Elapsed dwell [s]
    bDone       : BOOL;    // 完成 / Done
    bFault      : BOOL;    // 故障 / Fault
END_VAR
VAR
    rCoolS   : REAL;       // 已冷却 [s] / Elapsed cooling [s]
    rHeatS   : REAL;       // 升温耗时 [s] / Heat-up elapsed [s]
    rDtS     : REAL;       // 本周期时长 [s] / Cycle time [s]
    rLimitS  : REAL;       // 超时上限 [s] / Timeout limit [s]
    bInBand  : BOOL;       // 温度入带 / In band
END_VAR
VAR CONSTANT
    ST_IDLE  : INT := 0;   // 空闲 / Idle
    ST_HEAT  : INT := 10;  // 升温 / Heating
    ST_BOND  : INT := 20;  // 粘合 / Bonding
    ST_COOL  : INT := 30;  // 冷却 / Cooling
    ST_DONE  : INT := 40;  // 完成 / Done
    ST_FAULT : INT := 90;  // 故障 / Fault
    DL_EPS   : REAL := 1.0E-9;   // 周期零闸 [-] / Cycle gate
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
END_VAR

// 周期时长为 0 或非法时按 100 ms 兜底，避免时间永不累加导致状态卡死
IF (rScanMs > DL_EPS) AND (rScanMs < DL_BIG) THEN
    rDtS := rScanMs / 1000.0;
ELSE
    rDtS := 0.1;
END_IF;

bDone := FALSE;
bFault := FALSE;
bHeater := FALSE;
bNipRoll := FALSE;

bInBand := FALSE;
IF (rTempC > -DL_BIG) AND (rTempC < DL_BIG) THEN
    IF rTempC >= (rSpC - rTolC) AND rTempC <= (rSpC + rTolC) THEN
        bInBand := TRUE;
    END_IF;
END_IF;

IF bStop THEN
    nState := ST_IDLE;
    rDwellS := 0.0;
    rCoolS := 0.0;
    rHeatS := 0.0;
END_IF;

CASE nState OF
ST_IDLE:
    rDwellS := 0.0;
    rCoolS := 0.0;
    rHeatS := 0.0;
    // bStop 与 bStart 同时为真时按停止优先，否则会在停止指令下重新起机
    IF bStart AND NOT bStop THEN
        nState := ST_HEAT;
    END_IF;

ST_HEAT:
    bHeater := TRUE;
    rHeatS := rHeatS + rDtS;
    rLimitS := 3.0 * rDwellNeedS + 60.0;
    IF bInBand THEN
        nState := ST_BOND;
        rDwellS := 0.0;
    ELSIF rHeatS > rLimitS THEN
        nState := ST_FAULT;
    END_IF;

ST_BOND:
    // 粘合期继续加热保温，同时轧辊合压
    bHeater := TRUE;
    bNipRoll := TRUE;
    IF NOT bInBand THEN
        // 温度掉出带：回升温，驻留与升温计时同时清零。
        // 只清驻留不清升温，会让刚回温的下一周期立刻撞上超时上限、误判故障。
        nState := ST_HEAT;
        rDwellS := 0.0;
        rHeatS := 0.0;
    ELSE
        rDwellS := rDwellS + rDtS;
        IF rDwellS >= rDwellNeedS THEN
            nState := ST_COOL;
            rCoolS := 0.0;
        END_IF;
    END_IF;

ST_COOL:
    // 冷却期停加热、保持轧辊与风机，防止骤冷起皱
    bNipRoll := TRUE;
    rCoolS := rCoolS + rDtS;
    IF rCoolS >= rCoolNeedS THEN
        nState := ST_DONE;
    END_IF;

ST_DONE:
    bDone := TRUE;
    IF NOT bStart THEN
        nState := ST_IDLE;
    END_IF;

ST_FAULT:
    bFault := TRUE;
    IF NOT bStart THEN
        nState := ST_IDLE;
    END_IF;

ELSE
    // 未知状态回空闲，绝不停在未知态
    nState := ST_IDLE;
END_CASE;
END_FUNCTION_BLOCK
