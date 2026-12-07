(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistHarmonicThd
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·电能质量
 * 功能 (Function)       :
 *   谐波总畸变率与 K 因子：THD 用 2~16 次谐波有效值平方和开方除以基波。
 *   THD 与 THD-R 分开给：前者除基波（电网考核口径），后者除总有效值（设备发热口径），
 *   轻载时两者差很大，只报一个会在变压器选型上出错。
 *   K 因子 = Σ(Ih²·h²)/ΣIh²（含基波），是选 K 级变压器的直接依据，
 *   K-13 变压器能带 K 因子 13 的负荷，普通变压器带 K>4 的负荷会过热。
 *   谐波次数由数组下标 +2 推出（aMag[0] 为 2 次），避免再传一个次数数组。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB/T 14549（公用电网谐波）、GB/T 17626.7（谐波测量）、IEEE 519、UL 1561（K 级变压器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；基波 ≤0 或谐波次数越界返回 FALSE；THD 上限钳到 500%
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nH            : INT                      ｜ 谐波项数 2..15（2~16 次）
// [IN  ] aMag_A        : ARRAY[0..15] OF REAL     ｜ 各次谐波有效值 A（aMag[0]=2 次）
// [IN  ] fFund_A       : REAL                     ｜ 基波有效值 A
// [IN  ] fThdLimit     : REAL                     ｜ THD 限值 %（GB/T 14549 电压等级对应）
// [OUT ] fThd          : REAL                     ｜ 总谐波畸变率 %（除基波）
// [OUT ] fThdR         : REAL                     ｜ THD-R %（除总有效值）
// [OUT ] fKFactor      : REAL                     ｜ K 因子
// [OUT ] nWorstH       : INT                      ｜ 幅值最大的谐波次数
// [OUT ] bOk           : BOOL                     ｜ THD 未超限
// 计算口径 / formula: THD=√(ΣIh²)/I1；THD-R=√(ΣIh²)/√(I1²+ΣIh²)；K=Σ(Ih²h²)/ΣIh²
// 调用示例 / usage:
//   bOk := FC_DL_DistHarmonicThd(nH := 14, aMag_A := aH, fFund_A := 200.0,
//            fThdLimit := 5.0, fThd => fT, fThdR => fTr, fKFactor => fK,
//            nWorstH => nW, bOk => bP);
//   // 5 次 40 A、7 次 22 A、其余 12 项平方和 144 → ΣIh²=2228 → THD=√2228/200=23.6%
//   // 超 5% 限值；若其余主要落在 11 次：K = (40000+40000+23716+17424)/42228 ≈ 2.9
// 扫描周期 / scan:  每 200 ms~1 s 调用一次（需 10 周波以上窗口）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistHarmonicThd : BOOL
VAR_INPUT
    nH             : INT;
    aMag_A         : ARRAY[0..15] OF REAL;
    fFund_A        : REAL;
    fThdLimit      : REAL;
END_VAR
VAR_OUTPUT
    fThd           : REAL;
    fThdR          : REAL;
    fKFactor       : REAL;
    nWorstH        : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    h              : INT;
    fSq            : REAL;
    fTot2          : REAL;
    fKnum          : REAL;
    fMax           : REAL;
    nW             : INT;
END_VAR
FC_DL_DistHarmonicThd := FALSE;
fThd := 0.0; fThdR := 0.0; fKFactor := 0.0; nWorstH := 0; bOk := FALSE;

// 段 1｜输入域
IF (nH < 2) OR (nH > 15) THEN
    RETURN;
END_IF;
IF fFund_A <= 0.0 THEN
    RETURN;
END_IF;
IF (fThdLimit <= 0.0) OR (fThdLimit > 100.0) THEN
    RETURN;
END_IF;

// 段 2｜平方和与 K 因子分子（含基波）
fSq := 0.0;
fKnum := fFund_A * fFund_A;
fTot2 := fFund_A * fFund_A;
fMax := 0.0;
nW := 0;
FOR i := 0 TO nH - 1 DO
    IF aMag_A[i] < 0.0 THEN
        RETURN;
    END_IF;
    h := i + 2;
    fSq := fSq + aMag_A[i] * aMag_A[i];
    fKnum := fKnum + aMag_A[i] * aMag_A[i] * INT_TO_REAL(h) * INT_TO_REAL(h);
    fTot2 := fTot2 + aMag_A[i] * aMag_A[i];
    IF aMag_A[i] > fMax THEN
        fMax := aMag_A[i];
        nW := h;
    END_IF;
END_FOR;

// 段 3｜THD（除基波）与 THD-R（除总有效值）
fThd := SQRT(fSq) / fFund_A * 100.0;
IF fThd > 500.0 THEN
    fThd := 500.0;
END_IF;
IF fTot2 > 0.0 THEN
    fThdR := SQRT(fSq) / SQRT(fTot2) * 100.0;
END_IF;

// 段 4｜K 因子与限值判定
IF fTot2 > 0.0 THEN
    fKFactor := fKnum / fTot2;
END_IF;
nWorstH := nW;
IF fThd <= fThdLimit THEN
    bOk := TRUE;
END_IF;
FC_DL_DistHarmonicThd := TRUE;
END_FUNCTION
