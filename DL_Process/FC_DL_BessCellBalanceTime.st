(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessCellBalanceTime
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能·均衡时间
 * 功能 (Function)       :
 *   电芯被动均衡所需时间估算与可行性判定。
 *     ΔAh = Cap × (SOCmax − SOCmin)/100
 *     t = ΔAh / (Ibal × ηbal)
 *   为什么要算这个数：被动均衡电流通常只有 50~200 mA，对 280 Ah 电芯，1% 的 SOC 差
 *   就要 14 h 以上；运维若按“均衡一晚上就好”安排，压差根本压不下来，反而误判电芯坏。
 *     t > 24 h 时置 bTooLong，提示改用主动均衡或直接更换落后单体，而不是继续等。
 *   Ibal ≤ 0（均衡未投入或已闭锁）直接判不可行，不返回无穷大。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只估算时间，不启停均衡；电流非正时 bOk=FALSE 且时间输出 0
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCapAh        : REAL                     ｜ 单体额定容量 Ah（1..1000）
// [IN  ] fSocMaxPct    : REAL                     ｜ 最高单体 SOC %（0..100）
// [IN  ] fSocMinPct    : REAL                     ｜ 最低单体 SOC %（0..100）
// [IN  ] fBalA         : REAL                     ｜ 均衡电流 A（0..5）
// [IN  ] fBalEffPct    : REAL                     ｜ 均衡占空比/效率 %（1..100）
// [OUT ] fDeltaAh      : REAL                     ｜ 需搬移的电荷量 Ah
// [OUT ] fHours        : REAL                     ｜ 估算均衡时间 h
// [OUT ] bTooLong      : BOOL                     ｜ 超过 24 h，建议改策略
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: ΔAh = Cap·ΔSOC/100；t = ΔAh/(Ibal·η)
// 调用示例 / usage:
//   bOk := FC_DL_BessCellBalanceTime(fCapAh := 280.0, fSocMaxPct := 71.0,
//            fSocMinPct := 69.5, fBalA := 0.1, fBalEffPct := 60.0, fDeltaAh => fD,
//            fHours => fH, bTooLong => bT, bOk => bV);
//   // ΔAh = 280×1.5/100 = 4.2 Ah；t = 4.2/(0.1×0.6) = 70 h → 远超 24 h
// 扫描周期 / scan:  每日或每次均衡请求时评估一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessCellBalanceTime : BOOL
VAR_INPUT
    fCapAh         : REAL;
    fSocMaxPct     : REAL;
    fSocMinPct     : REAL;
    fBalA          : REAL;
    fBalEffPct     : REAL;
END_VAR
VAR_OUTPUT
    fDeltaAh       : REAL;
    fHours         : REAL;
    bTooLong       : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fDeltaAh := 0.0; fHours := 0.0; bTooLong := FALSE;
IF (fCapAh <= 0.0) OR (fBalA <= 0.0) OR (fBalEffPct <= 0.0) OR (fBalEffPct > 100.0) THEN
    FC_DL_BessCellBalanceTime := FALSE;
    RETURN;
END_IF;
IF (fSocMaxPct < 0.0) OR (fSocMaxPct > 100.0) OR (fSocMinPct < 0.0) OR (fSocMinPct > 100.0) THEN
    FC_DL_BessCellBalanceTime := FALSE;
    RETURN;
END_IF;
IF fSocMaxPct < fSocMinPct THEN
    // 极值接反，说明采集通道错位
    FC_DL_BessCellBalanceTime := FALSE;
    RETURN;
END_IF;

// 段 1｜需要搬移的电荷量
fDeltaAh := fCapAh * (fSocMaxPct - fSocMinPct) / 100.0;

// 段 2｜被动均衡时间
fHours := fDeltaAh / (fBalA * (fBalEffPct / 100.0));
bTooLong := fHours > 24.0;

bOk := TRUE;
FC_DL_BessCellBalanceTime := bOk;
END_FUNCTION
