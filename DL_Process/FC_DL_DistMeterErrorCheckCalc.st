(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistMeterErrorCheckCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（计量装置误差）
 * 功能 (Function)       :
 *   电能计量装置综合误差合成与超差判定：CT 比差 + PT 比差 + 表误差，
 *   再加角差项 0.0291×(δct - δpt)×tanφ。
 *   为什么角差不能忽略：轻载、低功率因数时 tanφ 很大，0.1 度的角差能贡献
 *   0.3% 以上的误差，而轻载恰恰是很多工厂夜间的主要工况——计量偏差不多，
 *   但一年下来差的是真金白银，且超额部分会被考核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 448 电能计量装置技术管理规程
 *                         （综合误差合成式与准确级配置）、JJG 313 测量用电流互感器、
 *                         JJG 314 测量用电压互感器、GB/T 17215 静止式电能表；
 *                         0.0291 为 tan(1') 的数值，源自角差单位（分）转弧度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 TAN/ACOS
 * 接口约定 (Contract)   : 比差单位 %，角差单位「分」（1' = 1/60 度）；
 *                         综合误差符号按「正=多计（多收用户）」约定；
 *                         判定按装置类别给限值（I 类 0.2 级 ±0.7%）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   γ = f_ct + f_pt + f_m + 0.0291 × (δ_ct - δ_pt) × tanφ
//   其中 f 为比差[%]、δ 为角差[']、φ = acos(pf)
//   判据：|γ| <= rLimitPct → 合格
// 调用示例 / usage:
//   rG := FC_DL_DistMeterErrorCheckCalc(rCtRatioErrPct := -0.10, rCtAngleMin := 10.0,
//           rPtRatioErrPct := 0.05, rPtAngleMin := 5.0, rMeterErrPct := 0.20,
//           rPf := 0.85, rLimitPct := 0.7, rTotalErrPct => rG,
//           rAngleTermPct => rAt, bOk => bOk);
// 扫描周期 / 按需（计量装置周期检定或改造后校核）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；须与检定报告比对）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DistMeterErrorCheckCalc : REAL
VAR_INPUT
    rCtRatioErrPct : REAL;  // CT 比差 [%]
    rCtAngleMin    : REAL;  // CT 角差 [']
    rPtRatioErrPct : REAL;  // PT 比差 [%]
    rPtAngleMin    : REAL;  // PT 角差 [']
    rMeterErrPct   : REAL;  // 电能表误差 [%]
    rPf            : REAL;  // 运行功率因数
    rLimitPct      : REAL;  // 综合误差限值 [%]
END_VAR
VAR_OUTPUT
    rTotalErrPct : REAL;  // 综合误差 [%]
    rAngleTermPct: REAL;  // 角差项 [%]
    bOk          : BOOL;  // TRUE = 未超差
END_VAR
VAR CONSTANT
    DL_K    : REAL := 0.0291;   // tan(1') ≈ 0.0291%
    DL_EPS  : REAL := 0.0001;
    DL_PFLO : REAL := 0.05;
    DL_PFHI : REAL := 0.999;
END_VAR
VAR
    rPfC : REAL;
    rPhi : REAL;
    rTan : REAL;
    rAng : REAL;
END_VAR

// 段 1｜预置
rTotalErrPct := 0.0;
rAngleTermPct := 0.0;
bOk := FALSE;

// 段 2｜角差项（tanφ 由 acos(pf) 得；pf 钳位防 acos 边界）
rPfC := LIMIT(DL_PFLO, rPf, DL_PFHI);
rPhi := ACOS(rPfC);
rTan := TAN(rPhi);
rAng := DL_K * (rCtAngleMin - rPtAngleMin) * rTan;
rAngleTermPct := rAng;

// 段 3｜合成与判定
rTotalErrPct := rCtRatioErrPct + rPtRatioErrPct + rMeterErrPct + rAng;
bOk := ABS(rTotalErrPct) <= rLimitPct;

FC_DL_DistMeterErrorCheckCalc := rTotalErrPct;
END_FUNCTION
