(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistShortCircuitDuty
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·短路校核
 * 功能 (Function)       :
 *   短路电流校核（阻抗法）：Ik = Un/(√3·ΣZ)，峰值按 κ·√2·Ik。
 *   κ 是冲击系数，取值由 R/X 决定：远离发电机端取 1.8，靠近变压器取 1.5~1.6，
 *   做成输入而不是按 1.8 一刀切——用 1.8 校核断路器动稳定会偏严，选型成本上去。
 *   校核对象是断路器的额定短路开断电流 Icu 与动稳定峰值，两者都要过，
 *   只看 Ik 不看峰值会漏掉动稳定失效（触头斥开、母排变形）。
 *   余量按 (Icu−Ik)/Icu 给，<10% 提示选型偏紧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB/T 15544.1（IEC 60909 短路电流计算）、GB 50054 第 4 章、GB 14048.2（低压断路器）、冲击系数 κ 取值表（GB/T 15544 表 1）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；阻抗或电压非正返回 FALSE；峰值按 κ×√2×Ik
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fUn_kV        : REAL                     ｜ 系统标称线电压 kV
// [IN  ] fZsrc_ohm     : REAL                     ｜ 系统侧等效阻抗 Ω（折算到该电压等级）
// [IN  ] fZcab_ohm     : REAL                     ｜ 电缆/线路阻抗 Ω
// [IN  ] fKappa        : REAL                     ｜ 冲击系数 1.0~2.0（典型 1.8）
// [IN  ] fIcu_kA       : REAL                     ｜ 断路器额定短路开断电流 kA
// [OUT ] fIk_ka        : REAL                     ｜ 三相短路电流有效值 kA
// [OUT ] fIpeak_ka     : REAL                     ｜ 短路冲击峰值 kA
// [OUT ] fMarginPct    : REAL                     ｜ 开断能力余量 %
// [OUT ] bBreakerOk    : BOOL                     ｜ Icu ≥ Ik（开断能力足够）
// [OUT ] bPeakOk       : BOOL                     ｜ 峰值 ≤ 2.1×Icu（动稳定足够，按 GB 14048.2 惯例）
// 计算口径 / formula: Ik=Un/(√3×(Zs+Zc))；Ipeak=κ×√2×Ik
// 调用示例 / usage:
//   bOk := FC_DL_DistShortCircuitDuty(fUn_kV := 0.4, fZsrc_ohm := 0.008,
//            fZcab_ohm := 0.004, fKappa := 1.5, fIcu_kA := 50.0,
//            fIk_ka => fIk, fIpeak_ka => fIp, fMarginPct => fM,
//            bBreakerOk => bB, bPeakOk => bPk);
//   // Z=0.012 Ω：Ik = 400/(1.732×0.012) = 19.25 kA；Ipeak = 1.5×1.414×19.25 = 40.8 kA
//   // Icu 50 ≥ 19.25 合格，余量 61.5%；峰值 40.8 ≤ 105 合格 → 断路器选型宽松，可降档
// 扫描周期 / scan:  设计核算时调用，或运行中每 1 s 校核一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistShortCircuitDuty : BOOL
VAR_INPUT
    fUn_kV         : REAL;
    fZsrc_ohm      : REAL;
    fZcab_ohm      : REAL;
    fKappa         : REAL;
    fIcu_kA        : REAL;
END_VAR
VAR_OUTPUT
    fIk_ka         : REAL;
    fIpeak_ka      : REAL;
    fMarginPct     : REAL;
    bBreakerOk     : BOOL;
    bPeakOk        : BOOL;
END_VAR
VAR
    fZ             : REAL;
    fIk            : REAL;
END_VAR
FC_DL_DistShortCircuitDuty := FALSE;
fIk_ka := 0.0; fIpeak_ka := 0.0; fMarginPct := 0.0; bBreakerOk := FALSE; bPeakOk := FALSE;

// 段 1｜输入域
IF (fUn_kV <= 0.0) OR (fZsrc_ohm <= 0.0) OR (fZcab_ohm < 0.0) THEN
    RETURN;
END_IF;
IF (fKappa < 1.0) OR (fKappa > 2.0) THEN
    RETURN;
END_IF;
IF (fIcu_kA <= 0.0) THEN
    RETURN;
END_IF;

// 段 2｜阻抗法短路电流（Un 用 V 折算：kV×1000）
fZ := fZsrc_ohm + fZcab_ohm;
IF fZ < 1.0E-6 THEN
    RETURN;
END_IF;
fIk := (fUn_kV * 1000.0) / (1.7320508 * fZ) / 1000.0;
fIk_ka := fIk;

// 段 3｜冲击峰值
fIpeak_ka := fKappa * 1.4142136 * fIk;

// 段 4｜开断能力与动稳定分别校核
IF fIcu_kA >= fIk THEN
    bBreakerOk := TRUE;
    fMarginPct := (fIcu_kA - fIk) / fIcu_kA * 100.0;
END_IF;
IF fIpeak_ka <= (2.1 * fIcu_kA) THEN
    bPeakOk := TRUE;
END_IF;
FC_DL_DistShortCircuitDuty := TRUE;
END_FUNCTION
