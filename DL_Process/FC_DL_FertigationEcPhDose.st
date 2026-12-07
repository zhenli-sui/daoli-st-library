(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FertigationEcPhDose
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业水肥一体化
 * 功能 (Function)       : 水肥一体机的配肥核算：由"目标 EC / 实测 EC / 母液 EC"算
 *                         母液注入比例，由"目标 pH / 实测 pH / 酸当量"算加酸量，并
 *                         校验 A/B 罐比例是否在作物允许带内。四个现场要点：① EC 与
 *                         注入比例是线性关系，但母液 EC 会随桶内液位与温度漂移，
 *                         写死一个数就会越用越偏；② 加酸的 pH 响应是强非线性的（缓冲
 *                         区），只能小步逼近，不能按比例一次到位；③ A/B 罐必须等量
 *                         注入，比例失衡会沉淀堵滴头；④ 高 EC 时先看是否缺水（浓缩），
 *                         直接加肥会把根区盐分顶到致死值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据水肥一体化 EC/pH 调控通行做法
 *                         （母液稀释线性关系、酸碱中和当量）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 注入比例上限按 nMaxInjectPct 截断（默认 30%），截断置
 *                         bClipped；pH 偏差大于 0.8 时只给"步进量"并置 bPhStepped，
 *                         避免一次加酸过冲。rRatioAb 偏离 1.0 超 5% 置 bAbMismatch。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rEcTarget   : REAL ｜ 目标 EC mS/cm
// [IN   ] rEcActual   : REAL ｜ 实测 EC mS/cm
// [IN   ] rEcMother   : REAL ｜ 母液 EC mS/cm
// [IN   ] rPhTarget   : REAL ｜ 目标 pH
// [IN   ] rPhActual   : REAL ｜ 实测 pH
// [IN   ] rAcidMlPerPh: REAL｜ 每 0.1pH 所需酸量 mL/m3
// [IN   ] rRatioAb     : REAL｜ A/B 罐实际流量比
// [IN   ] nMaxInjectPct: INT ｜ 注入比例上限 %
// [OUT  ] rInjectPct  : REAL ｜ 母液注入比例 %
// [OUT  ] rAcidMl     : REAL ｜ 加酸量 mL/m3
// [OUT  ] rEcGap      : REAL ｜ EC 偏差 mS/cm
// [OUT  ] bDiluteFirst: BOOL ｜ 应先稀释（EC 超目标 20% 以上）
// [OUT  ] bPhStepped  : BOOL ｜ 加酸按步进限幅
// [OUT  ] bAbMismatch : BOOL ｜ A/B 比例失衡
// [OUT  ] bClipped    : BOOL ｜ 注入比例被截断
// [OUT  ] bBad        : BOOL ｜ 参数非法
// [RET  ] 注入比例 %  : REAL
// 计算口径 / formula: pct = (ECt-ECa)/(ECm-ECt)*100；酸量 = |pHt-pHa|*10*酸当量
// 调用示例 / usage: r := FC_DL_FertigationEcPhDose(rEcTarget := 2.2, rEcActual := 1.6,
//   rEcMother := 120.0, rPhTarget := 5.8, rPhActual := 6.4, rAcidMlPerPh := 12.0,
//   rRatioAb := 1.0, nMaxInjectPct := 30, rInjectPct => rPct, rAcidMl => rAcid,
//   rEcGap => rGap, bDiluteFirst => bDil, bPhStepped => bStep, bAbMismatch => bAb,
//   bClipped => bCl, bBad => bBd);
// 扫描周期 / scan:  10 s 级调用；纯代数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FertigationEcPhDose : REAL
VAR_INPUT
    rEcTarget    : REAL;
    rEcActual    : REAL;
    rEcMother    : REAL;
    rPhTarget    : REAL;
    rPhActual    : REAL;
    rAcidMlPerPh : REAL := 10.0;
    rRatioAb     : REAL := 1.0;
    nMaxInjectPct: INT := 30;
END_VAR
VAR_OUTPUT
    rInjectPct  : REAL;
    rAcidMl     : REAL;
    rEcGap      : REAL;
    bDiluteFirst: BOOL;
    bPhStepped  : BOOL;
    bAbMismatch : BOOL;
    bClipped    : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rPhGap : REAL;
    rPct   : REAL;
    nMaxPct: REAL;
END_VAR

FC_DL_FertigationEcPhDose := 0.0;
rInjectPct := 0.0;
rAcidMl := 0.0;
rEcGap := 0.0;
bDiluteFirst := FALSE;
bPhStepped := FALSE;
bAbMismatch := FALSE;
bClipped := FALSE;
bBad := FALSE;

IF (rEcTarget <= 0.0) OR (rEcMother <= 0.0) OR (rEcMother <= rEcTarget)
   OR (rPhTarget < 3.0) OR (rPhTarget > 9.0) OR (rPhActual < 3.0) OR (rPhActual > 12.0)
   OR (nMaxInjectPct <= 0) OR (nMaxInjectPct > 100) OR (rAcidMlPerPh <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rEcGap := rEcTarget - rEcActual;

// EC 已超目标 20% 以上：先稀释，不加肥
IF rEcActual > rEcTarget * 1.2 THEN
    bDiluteFirst := TRUE;
    rInjectPct := 0.0;
ELSE
    rPct := rEcGap / (rEcMother - rEcTarget) * 100.0;
    IF rPct < 0.0 THEN
        rPct := 0.0;
    END_IF;
    nMaxPct := INT_TO_REAL(nMaxInjectPct);
    IF rPct > nMaxPct THEN
        rPct := nMaxPct;
        bClipped := TRUE;
    END_IF;
    rInjectPct := rPct;
END_IF;

// pH：偏差大只给 0.3pH 的步进量，避免缓冲区过冲
rPhGap := rPhActual - rPhTarget;
IF rPhGap > 0.0 THEN
    IF rPhGap > 0.8 THEN
        rPhGap := 0.3;
        bPhStepped := TRUE;
    END_IF;
    rAcidMl := rPhGap * 10.0 * rAcidMlPerPh;
END_IF;

IF (rRatioAb < 0.95) OR (rRatioAb > 1.05) THEN
    bAbMismatch := TRUE;
END_IF;

FC_DL_FertigationEcPhDose := rInjectPct;
END_FUNCTION
