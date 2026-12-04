(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioGrowthRateFit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（细胞培养）
 * 功能 (Function)       :
 *   由两次采样点求比生长速率：μ = ln(X2/X1)/(t2−t1)，倍增时间 td = ln2/μ。
 *   ① 必须用**自然对数**：用 log10 会让 μ 小 2.303 倍，倍增时间被放大同样倍数，
 *      看起来"细胞长慢了"，于是去调培养基——方向完全错；
 *   ② 两点法的结果对噪声极敏感（活细胞密度计数误差 ±10% → μ 误差可达 ±30%），
 *      故本件同时输出 bSteepCheck：当 μ 对应的倍增时间短于 4 h 或长于 200 h 时置位，
 *      提示先用多点回归复核；
 *   ③ X≤0 或时间不倒序一律判非法，不返回"μ=0"——把"数据坏了"说成"没长"，
 *      会让趋势判断彻底失效。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生物反应工程原理》第 6 章
 *                         指数生长期动力学 dX/dt = μX 的积分形式；取自然对数按
 *                         GB 3102 与数学惯例核对
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；LN 运算
 * 接口约定 (Contract)   : rX1>0、rX2>0、rDtH>0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rX1    : REAL ｜ 前一次细胞密度（任意一致单位，如 1e6/mL 或 g/L）
// [IN ] rX2    : REAL ｜ 后一次细胞密度（与 rX1 同单位）
// [IN ] rDtH   : REAL ｜ 两次采样间隔 h
// [OUT] rMu    : REAL ｜ 比生长速率 1/h
// [OUT] rTdH   : REAL ｜ 倍增时间 h
// [OUT] rRatio : REAL ｜ X2/X1 增长倍数
// [OUT] bSteepCheck : BOOL ｜ μ 落在可疑区间（td<4 h 或 td>200 h），宜多点复核
// [OUT] bBad   : BOOL ｜ 入参非法
// [RET] 有效   : BOOL（= NOT bBad）
// 计算口径 / formula: μ=LN(X2/X1)/Δt；td=ln2/μ；ratio=X2/X1
// 调用示例 / usage:
//   // 0 时 2.0e6/mL，48 时 18.0e6/mL
//   bOk := FC_DL_PharmaBioGrowthRateFit(rX1 := 2.0, rX2 := 18.0, rDtH := 48.0,
//            rMu => rM, rTdH => rT, rRatio => rR, bSteepCheck => bS, bBad => bB);
//   // ratio=9 → μ=ln9/48≈0.0458 1/h；td≈15.1 h
// 扫描周期 / scan:  每次取样核对时调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioGrowthRateFit : BOOL
VAR_INPUT
    rX1  : REAL;
    rX2  : REAL;
    rDtH : REAL;
END_VAR
VAR_OUTPUT
    rMu         : REAL;
    rTdH        : REAL;
    rRatio      : REAL;
    bSteepCheck : BOOL;
    bBad        : BOOL;
END_VAR
VAR CONSTANT
    DL_LN2  : REAL := 0.69314718;
    DL_TD_LO: REAL := 4.0;      // 倍增时间可疑下界 h
    DL_TD_HI: REAL := 200.0;    // 倍增时间可疑上界 h
END_VAR

FC_DL_PharmaBioGrowthRateFit := FALSE;
rMu := 0.0; rTdH := 0.0; rRatio := 0.0; bSteepCheck := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rX1 <= 0.0) OR (rX2 <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;
IF rDtH <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜增长倍数与比生长速率（自然对数）
rRatio := rX2 / rX1;
rMu := LN(rRatio) / rDtH;

// 段 3｜倍增时间：μ≤0（密度下降）时不定义，输出 0 并由 bSteepCheck 报告
IF rMu > 0.0 THEN
    rTdH := DL_LN2 / rMu;
    IF (rTdH < DL_TD_LO) OR (rTdH > DL_TD_HI) THEN
        bSteepCheck := TRUE;
    END_IF;
ELSE
    rTdH := 0.0;
    bSteepCheck := TRUE;    // 负增长属异常工况，同样提示复核
END_IF;

FC_DL_PharmaBioGrowthRateFit := TRUE;
END_FUNCTION
