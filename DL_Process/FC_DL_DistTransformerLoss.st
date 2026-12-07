(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistTransformerLoss
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·变压器
 * 功能 (Function)       :
 *   变压器铁损+铜损与效率：铁损恒定，铜损随负载率平方变化，两者量级差 3~5 倍。
 *   最优负载率 β_opt = √(P0/Pk)，典型配电变压器在 45%~60%——
 *   这就是“变压器别满载跑”的量化依据：满载时铜损是铁损的 4 倍以上。
 *   效率用 P/(P+loss) 而不是查表，因为 P0/Pk 随硅钢牌号与运行年限变化，
 *   现场用出厂试验值代入即可，不必依赖铭牌效率。
 *   负载率 0 时效率无定义，置 0 并返回 TRUE（空载不是故障）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；DL/T 572 第 5 章、GB/T 6451（油浸式电力变压器技术参数）、GB 20052（变压器能效限定值）、变压器最优负载率 β=√(P0/Pk)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；额定容量或损耗参数非正返回 FALSE；空载时效率置 0
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSn_kva       : REAL                     ｜ 额定容量 kVA
// [IN  ] fLoadPct      : REAL                     ｜ 负载率 %（0~150）
// [IN  ] fP0_kw        : REAL                     ｜ 空载损耗（铁损）kW，出厂值
// [IN  ] fPk_kw        : REAL                     ｜ 额定负载损耗（铜损）kW，出厂值
// [IN  ] fPf           : REAL                     ｜ 负载功率因数
// [OUT ] fLoss_kw      : REAL                     ｜ 总损耗 kW
// [OUT ] fEff          : REAL                     ｜ 效率 %
// [OUT ] fOptLoadPct   : REAL                     ｜ 最优负载率 %
// [OUT ] bOverEcon     : BOOL                     ｜ 负载率超出经济区 30%~75%
// 计算口径 / formula: Ploss=P0+Pk×β²；η=P/(P+Ploss)×100；β_opt=√(P0/Pk)
// 调用示例 / usage:
//   bOk := FC_DL_DistTransformerLoss(fSn_kva := 1000.0, fLoadPct := 80.0,
//            fP0_kw := 1.7, fPk_kw := 10.3, fPf := 0.9, fLoss_kw => fL,
//            fEff => fE, fOptLoadPct => fOpt, bOverEcon => bOE);
//   // β=0.8：Ploss = 1.7+10.3×0.64 = 8.29 kW；P = 1000×0.8×0.9 = 720 kW
//   // η = 720/(728.29) = 98.86%；β_opt = √(1.7/10.3) = 40.6% → 80% 已超经济区
// 扫描周期 / scan:  每 5~60 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistTransformerLoss : BOOL
VAR_INPUT
    fSn_kva        : REAL;
    fLoadPct       : REAL;
    fP0_kw         : REAL;
    fPk_kw         : REAL;
    fPf            : REAL;
END_VAR
VAR_OUTPUT
    fLoss_kw       : REAL;
    fEff           : REAL;
    fOptLoadPct    : REAL;
    bOverEcon      : BOOL;
END_VAR
VAR
    fBeta          : REAL;
    fLoss          : REAL;
    fP             : REAL;
END_VAR
FC_DL_DistTransformerLoss := FALSE;
fLoss_kw := 0.0; fEff := 0.0; fOptLoadPct := 0.0; bOverEcon := FALSE;

// 段 1｜输入域
IF (fSn_kva <= 0.0) OR (fP0_kw <= 0.0) OR (fPk_kw <= 0.0) THEN
    RETURN;
END_IF;
IF (fLoadPct < 0.0) OR (fLoadPct > 150.0) THEN
    RETURN;
END_IF;
IF (fPf <= 0.0) OR (fPf > 1.0) THEN
    RETURN;
END_IF;

// 段 2｜铁损 + 铜损（铜损随 β²）
fBeta := fLoadPct / 100.0;
fLoss := fP0_kw + fPk_kw * fBeta * fBeta;
fLoss_kw := fLoss;

// 段 3｜效率：空载无定义，置 0 但不判故障
fP := fSn_kva * fBeta * fPf;
IF fP > 0.0 THEN
    fEff := fP / (fP + fLoss) * 100.0;
END_IF;

// 段 4｜最优负载率与经济区
fOptLoadPct := SQRT(fP0_kw / fPk_kw) * 100.0;
IF (fLoadPct < 30.0) OR (fLoadPct > 75.0) THEN
    bOverEcon := TRUE;
END_IF;
FC_DL_DistTransformerLoss := TRUE;
END_FUNCTION
