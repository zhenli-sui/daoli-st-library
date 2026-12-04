(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticTunnelFhCalc
 * 类型 (Type)           : FC（纯状态推进，调用方持有累计值）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（隧道去热原）
 * 功能 (Function)       :
 *   隧道烘箱去热原段的 FH 值累积：FH = Σ Δt(min) × 10^((T−160)/20)，以 160 ℃ 为
 *   参比、z = 20 ℃。玻璃瓶去热原的通行判据是 FH ≥ 1,000（等效 160 ℃ 保持 1000 min），
 *   不是"到温即合格"。
 *   ① 速率因子必须按分钟积分：拿秒当分钟会让 FH 虚高 60 倍，是最常见的验收造假来源；
 *   ② T < 100 ℃ 时速率因子已在 10^-3 量级，仍照实累加——冷段不是 0，只是贡献极小，
 *      直接截零会在低温长滞留的工况下少算；
 *   ③ 探头超量程（<0 或 >400 ℃）判坏值并**不累加**，避免热电偶断线（读数冲到上限）
 *      把 FH 一次拉满。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《中国药典》2020 版四部通则
 *                         1421（灭菌法）干热灭菌 FH 定义、EU GMP Annex 1（2022）
 *                         第 8.44 节去热原要求、PDA TR3 干热去热原验证指南第 4 章
 *                         （z 值 20 ℃ 与 160 ℃ 参比）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 需按固定周期调用；dt_min 与调用周期一致，否则积分失真
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rTempC     : REAL ｜ 当前探头温度（℃），有效域 0..400
// [IN ] rDtMin     : REAL ｜ 本次扫描代表的时间（min），如 1 s 周期填 0.016667
// [IN ] rFhIn      : REAL ｜ 调用方持有的累计 FH（首次调用填 0）
// [IN ] rFhTarget  : REAL ｜ 目标 FH，常规 1000.0
// [OUT] rFhOut     : REAL ｜ 累加后的 FH
// [OUT] rRate      : REAL ｜ 本扫描速率因子 10^((T−160)/20)（诊断用）
// [OUT] bReached   : BOOL ｜ 已达目标（rFhOut ≥ rFhTarget）
// [OUT] bBad       : BOOL ｜ 温度越量程 / 时间步非正
// [RET] 成功       : BOOL
// 计算口径 / formula: FH_out = FH_in + Δt × 10^((T−160)/20)；10^x 用 EXP(x·LN10) 实现
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticTunnelFhCalc(rTempC := rT, rDtMin := 0.016667,
//            rFhIn := rAcc, rFhTarget := 1000.0, rFhOut => rAcc, rRate => rR,
//            bReached => bDone, bBad => bB);
// 扫描周期 / scan:  放在 1 s 周期任务中；累计值由调用方保持（本件无内部状态）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容 CODESYS/TwinCAT
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticTunnelFhCalc : BOOL
VAR_INPUT
    rTempC    : REAL;     // 温度 / Temperature degC
    rDtMin    : REAL;     // 时间步 / Step in minutes
    rFhIn     : REAL;     // 累计输入 / FH accumulated
    rFhTarget : REAL;     // 目标 / Target FH
END_VAR
VAR_OUTPUT
    rFhOut    : REAL;     // 累计输出 / FH out
    rRate     : REAL;     // 速率因子 / Rate factor
    bReached  : BOOL;     // 达标 / Target reached
    bBad      : BOOL;     // 坏值 / Bad input
END_VAR
VAR
    rExp      : REAL;     // 指数 / Exponent
END_VAR
VAR CONSTANT
    DL_REF_C   : REAL := 160.0;    // 参比温度 / Reference temperature
    DL_Z_C     : REAL := 20.0;     // z 值 / z value
    DL_LN10    : REAL := 2.302585; // ln10
    DL_T_MIN   : REAL := 0.0;      // 温度下限 / Temp low
    DL_T_MAX   : REAL := 400.0;    // 温度上限 / Temp high
END_VAR

FC_DL_PharmaAsepticTunnelFhCalc := FALSE;
rFhOut := rFhIn;
rRate := 0.0;
bReached := FALSE;
bBad := FALSE;

// 段 1｜时间步必须为正：0 会让累计停滞而看似运行，负值会把 FH 往回扣
IF rDtMin <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜探头量程校验：断线常表现为读数顶到上限，必须拒绝而不是累加
IF (rTempC < DL_T_MIN) OR (rTempC > DL_T_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜速率因子 10^((T-160)/20)
rExp := (rTempC - DL_REF_C) / DL_Z_C * DL_LN10;
rRate := EXP(rExp);

// 段 4｜累加并判达标
rFhOut := rFhIn + rDtMin * rRate;
bReached := (rFhOut >= rFhTarget);

FC_DL_PharmaAsepticTunnelFhCalc := TRUE;
END_FUNCTION
