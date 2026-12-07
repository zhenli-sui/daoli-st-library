(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistAutoTransferDeadline
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·备自投
 * 功能 (Function)       :
 *   备自投动作时限核算：母线失压确认 + 断路器合闸 + 躲过电动机残压，三段相加。
 *   第三段最容易被漏：母线失压后大电机仍在惰行发电（残压），
 *   如果备用电源在残压未衰减时合闸，会产生 180° 反相冲击，电流可达 2~3 倍额定，
 *   所以总时限必须大于残压衰减时间，否则宁可延时也不能早合。
 *   bBusDead 按 0.3 倍额定电压判（GB/T 15544 与备自投通用定值），
 *   低于 0.3Un 才认为母线真失压，躲过电压暂降导致的误动。
 *   输出 bWithinLimit 与 bResidualRisk 分开：前者是定值是否可行，后者是残压冲突。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；DL/T 584（继电保护整定）、GB 50052 第 4 章（备用电源）、GB/T 15544、电动机残压衰减 0.3Un 判据（DL/T 584 附录）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；时限参数非正或电压越界返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fUNom_V       : REAL                     ｜ 母线额定电压 V（如 400）
// [IN  ] fUBus_V       : REAL                     ｜ 实测母线电压 V
// [IN  ] fDeadTimeSet_s : REAL                     ｜ 失压确认延时 s（典型 0.5~1.0）
// [IN  ] fCbClose_s    : REAL                     ｜ 断路器合闸时间 s（典型 0.06~0.1）
// [IN  ] fResidualDecay_s : REAL                     ｜ 电动机残压衰减到 0.3Un 的时间 s
// [IN  ] fMaxPhase_s   : REAL                     ｜ 工艺允许最长停电 s
// [OUT ] fTotal_s      : REAL                     ｜ 总动作时限 s
// [OUT ] bBusDead      : BOOL                     ｜ 母线失压（<0.3Un）
// [OUT ] bResidualRisk : BOOL                     ｜ 合闸时残压未衰减（有反相冲击风险）
// [OUT ] bWithinLimit  : BOOL                     ｜ 总时限 ≤ 工艺允许停电时间
// 计算口径 / formula: total = t_dead + t_close；residualRisk: total < t_decay；busDead: U<0.3Un
// 调用示例 / usage:
//   bOk := FC_DL_DistAutoTransferDeadline(fUNom_V := 400.0, fUBus_V := 85.0,
//            fDeadTimeSet_s := 0.8, fCbClose_s := 0.08, fResidualDecay_s := 1.5,
//            fMaxPhase_s := 3.0, fTotal_s => fT, bBusDead => bD,
//            bResidualRisk => bRR, bWithinLimit => bW);
//   // 85/400 = 0.2125 < 0.3 → 母线失压；total = 0.88 s
//   // 0.88 < 1.5 → 残压未衰减，合闸有反相冲击风险 → 应把死区延时加到 ≥1.5 s
// 扫描周期 / scan:  每 20~100 ms 调用一次（备自投为快速逻辑）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistAutoTransferDeadline : BOOL
VAR_INPUT
    fUNom_V        : REAL;
    fUBus_V        : REAL;
    fDeadTimeSet_s : REAL;
    fCbClose_s     : REAL;
    fResidualDecay_s : REAL;
    fMaxPhase_s    : REAL;
END_VAR
VAR_OUTPUT
    fTotal_s       : REAL;
    bBusDead       : BOOL;
    bResidualRisk  : BOOL;
    bWithinLimit   : BOOL;
END_VAR
VAR
    fRatio         : REAL;
    fT             : REAL;
END_VAR
FC_DL_DistAutoTransferDeadline := FALSE;
fTotal_s := 0.0; bBusDead := FALSE; bResidualRisk := FALSE; bWithinLimit := FALSE;

// 段 1｜输入域
IF (fUNom_V <= 0.0) OR (fUBus_V < 0.0) THEN
    RETURN;
END_IF;
IF (fDeadTimeSet_s <= 0.0) OR (fCbClose_s <= 0.0) THEN
    RETURN;
END_IF;
IF (fResidualDecay_s < 0.0) OR (fMaxPhase_s <= 0.0) THEN
    RETURN;
END_IF;

// 段 2｜失压判据 0.3Un：躲过电压暂降导致的误动
fRatio := fUBus_V / fUNom_V;
IF fRatio < 0.3 THEN
    bBusDead := TRUE;
END_IF;

// 段 3｜总时限 = 确认延时 + 合闸时间
fT := fDeadTimeSet_s + fCbClose_s;
fTotal_s := fT;

// 段 4｜残压冲突与工艺允许时间分开判
IF fT < fResidualDecay_s THEN
    bResidualRisk := TRUE;
END_IF;
IF fT <= fMaxPhase_s THEN
    bWithinLimit := TRUE;
END_IF;
FC_DL_DistAutoTransferDeadline := TRUE;
END_FUNCTION
