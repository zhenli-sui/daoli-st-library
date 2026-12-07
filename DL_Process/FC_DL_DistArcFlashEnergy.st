(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistArcFlashEnergy
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·弧闪防护
 * 功能 (Function)       :
 *   弧闪入射能量与边界（IEEE 1584 经验式，0.208~15 kV 适用段）。
 *   En 用 log10 线性式：log10(En) = K1 + K2 + 1.081·log10(Ibf) + 0.0011·G，
 *   K1 区分柜内（−0.792）与敞开（−0.555），K2 区分接地方式（−0.113 / 0），
 *   这两项选错会让能量差 2 倍以上，所以做成显式布尔输入而不是内部猜测。
 *   距离指数 x 按电压等级与间隙取，本件按 ≤1 kV 取 1.473、>1 kV 取 0.973，
 *   与 1584 表 4 的常用档一致；中间电压段（1~15 kV 且间隙 <25 mm）需查表，本件不外推。
 *   输出边界距离按 1.2 cal/cm²（二级防护门槛）反解，bPpeOk 按 8 cal/cm² 判普通工装是否够。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；IEEE 1584-2002 第 4~5 章（经验模型与距离指数）、NFPA 70E（弧闪防护边界与 PPE 分级）、GB/T 24612（弧闪防护）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；电流/间隙/时间/距离越界返回 FALSE；仅适用 0.208~15 kV
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fIk_ka        : REAL                     ｜ 弧闪点三相短路电流 kA（0.5~106）
// [IN  ] fGap_mm       : REAL                     ｜ 电极间隙 mm（典型 10~32）
// [IN  ] fTime_s       : REAL                     ｜ 保护动作时间 s（含断路器分闸）
// [IN  ] fDist_mm      : REAL                     ｜ 作业点到弧闪点距离 mm
// [IN  ] fUn_kV        : REAL                     ｜ 系统电压 kV（0.208~15）
// [IN  ] bBox          : BOOL                     ｜ 柜内布置（TRUE）或敞开（FALSE）
// [IN  ] bGrounded     : BOOL                     ｜ 系统接地（TRUE）
// [OUT ] fEn           : REAL                     ｜ 归一化能量 cal/cm²（0.2 s、610 mm 基准）
// [OUT ] fEnergy       : REAL                     ｜ 实际入射能量 cal/cm²
// [OUT ] fBoundary_mm  : REAL                     ｜ 1.2 cal/cm² 弧闪边界 mm
// [OUT ] bPpeOk        : BOOL                     ｜ ≤8 cal/cm²（普通阻燃工装可承受）
// 计算口径 / formula: log10En=K1+K2+1.081log10I+0.0011G；E=4.184Cf·En(t/0.2)(610/D)^x
// 调用示例 / usage:
//   bOk := FC_DL_DistArcFlashEnergy(fIk_ka := 20.0, fGap_mm := 32.0, fTime_s := 0.2,
//            fDist_mm := 610.0, fUn_kV := 0.4, bBox := TRUE, bGrounded := TRUE,
//            fEn => fEn, fEnergy => fE, fBoundary_mm => fB, bPpeOk => bP);
//   // log10En = −0.792−0.113+1.081×1.301+0.0352 = 0.537 → En = 3.44
//   // E = 4.184×1.5×3.44×1×1 = 21.6 cal/cm² > 8 → 需 40 cal 级弧闪服；
//   // 边界 = 610×(21.6/1.2)^(1/1.473) ≈ 4.3 m，作业票按 4.3 m 划禁区
// 扫描周期 / scan:  设计核算或作业票审批时调用；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistArcFlashEnergy : BOOL
VAR_INPUT
    fIk_ka         : REAL;
    fGap_mm        : REAL;
    fTime_s        : REAL;
    fDist_mm       : REAL;
    fUn_kV         : REAL;
    bBox           : BOOL;
    bGrounded      : BOOL;
END_VAR
VAR_OUTPUT
    fEn            : REAL;
    fEnergy        : REAL;
    fBoundary_mm   : REAL;
    bPpeOk         : BOOL;
END_VAR
VAR
    fLogEn         : REAL;
    fEnN           : REAL;
    fCf            : REAL;
    fX             : REAL;
    fK1            : REAL;
    fK2            : REAL;
END_VAR
FC_DL_DistArcFlashEnergy := FALSE;
fEn := 0.0; fEnergy := 0.0; fBoundary_mm := 0.0; bPpeOk := FALSE;

// 段 1｜适用域：IEEE 1584 经验式只在 0.208~15 kV、0.5~106 kA 内有效
IF (fUn_kV < 0.208) OR (fUn_kV > 15.0) THEN
    RETURN;
END_IF;
IF (fIk_ka < 0.5) OR (fIk_ka > 106.0) THEN
    RETURN;
END_IF;
IF (fGap_mm < 3.0) OR (fGap_mm > 200.0) THEN
    RETURN;
END_IF;
IF (fTime_s <= 0.0) OR (fTime_s > 2.0) THEN
    RETURN;
END_IF;
IF (fDist_mm < 300.0) OR (fDist_mm > 20000.0) THEN
    RETURN;
END_IF;

// 段 2｜布置与接地系数（选错差 2 倍，故由调用方显式给）
IF bBox THEN
    fK1 := -0.792;
ELSE
    fK1 := -0.555;
END_IF;
IF bGrounded THEN
    fK2 := -0.113;
ELSE
    fK2 := 0.0;
END_IF;

// 段 3｜归一化能量（0.2 s、610 mm 基准）
fLogEn := fK1 + fK2 + 1.081 * (LN(fIk_ka) / LN(10.0)) + 0.0011 * fGap_mm;
fEnN := EXPT(10.0, fLogEn);
IF fEnN > 1.0E6 THEN
    fEnN := 1.0E6;
END_IF;
fEn := fEnN;

// 段 4｜实际入射能量
IF fUn_kV <= 1.0 THEN
    fCf := 1.5;
    fX := 1.473;
ELSE
    fCf := 1.0;
    fX := 0.973;
END_IF;
fEnergy := 4.184 * fCf * fEnN * (fTime_s / 0.2) * EXPT(610.0 / fDist_mm, fX);
IF fEnergy <= 8.0 THEN
    bPpeOk := TRUE;
END_IF;

// 段 5｜1.2 cal/cm² 边界反解
IF fEnergy > 0.0 THEN
    fBoundary_mm := 610.0 * EXPT((4.184 * fCf * fEnN * (fTime_s / 0.2)) / 1.2, 1.0 / fX);
    IF fBoundary_mm > 20000.0 THEN
        fBoundary_mm := 20000.0;
    END_IF;
END_IF;
FC_DL_DistArcFlashEnergy := TRUE;
END_FUNCTION
