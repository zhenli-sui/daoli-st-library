(*==============================================================================
 * 组件名称 (Component)  : FB_DL_QuayCraneTwinLiftBalance
 * 类型 (Type)           : FB（港口：双箱吊具偏载与单箱脱落监视）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 双箱吊具（twin-lift）一次吊两只 20 尺箱，效率翻倍，但
 *                         两种事故很隐蔽：① 两箱重量差过大，吊具横梁偏载，长期
 *                         使用会造成销轴疲劳；② 一只箱的旋锁没锁上，起升后脱开，
 *                         此时总重只少了"一箱的量"，若只看总重会以为正常，实际
 *                         另一只箱在空中失衡。本件用"两路重量 + 两路旋锁到位"的
 *                         组合判四态：正常、偏载、单箱失锁、超载，并对偏载做持续
 *                         确认（避免称重跳变误报）。
 *                         与既有旋锁检查件（单箱 twistlock 判定）的差异点：本件是
 *                         双箱组合态与重量分布判据，不重复单箱到位逻辑。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据双箱吊具作业安全要求与
 *                         吊具横梁偏载限值（两侧载荷差不超过额定 10%）的工程
 *                         惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nState：0 待机（未起升）1 正常 2 偏载 3 单箱失锁
 *                         4 超载。bStop 为 TRUE 时要求停止起升/立即下降，
 *                         由外部串入起升许可（本件不做安全回路替代）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWeightA     : REAL ｜ A 侧重量（t）
// [IN   ] rWeightB     : REAL ｜ B 侧重量（t）
// [IN   ] bLockA       : BOOL ｜ A 侧旋锁四角全到位
// [IN   ] bLockB       : BOOL ｜ B 侧旋锁四角全到位
// [IN   ] bHoisting    : BOOL ｜ 正在起升（待机时不判）
// [IN   ] rRatedT      : REAL ｜ 吊具额定总载荷（t）
// [IN   ] rDiffLimitPct: REAL ｜ 允许偏载（% 额定），建议 10.0
// [IN   ] rSingleMinT  : REAL ｜ 单箱最小可信重量（t），建议 2.0
// [OUT  ] nState       : INT  ｜ 0 待机 1 正常 2 偏载 3 单箱失锁 4 超载
// [OUT  ] rTotalT      : REAL ｜ 总重（t）
// [OUT  ] rDiffPct     : REAL ｜ 偏载率（% 额定）
// [OUT  ] bStop        : BOOL ｜ 要求停止作业
// [OUT  ] bValid       : BOOL ｜ 参数合法
// 调用示例 / usage: fbTwin(rWeightA := rWa, rWeightB := rWb, bLockA := bLa,
//     bLockB := bLb, bHoisting := bHoist, rRatedT := 40.0, rDiffLimitPct := 10.0,
//     rSingleMinT := 2.0);
//   IF fbTwin.bStop THEN 禁止起升并提示"双箱异常：查旋锁与配载" END_IF
// 扫描周期 / scan:   有状态（偏载持续确认计时）；每周期调用，周期 50~200ms
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 为标准功能块，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_QuayCraneTwinLiftBalance
VAR_INPUT
    rWeightA      : REAL;
    rWeightB      : REAL;
    bLockA        : BOOL;
    bLockB        : BOOL;
    bHoisting     : BOOL;
    rRatedT       : REAL;
    rDiffLimitPct : REAL;
    rSingleMinT   : REAL;
END_VAR
VAR_OUTPUT
    nState   : INT;
    rTotalT  : REAL;
    rDiffPct : REAL;
    bStop    : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    tmDiff : TON;
    rDiff  : REAL;
END_VAR

bValid := (rRatedT > 0.0) AND (rDiffLimitPct > 0.0) AND (rSingleMinT > 0.0);
IF NOT bValid THEN
    nState := 0;
    bStop := FALSE;
    RETURN;
END_IF

rTotalT := rWeightA + rWeightB;
IF rTotalT > 0.0 THEN
    rDiff := ABS(rWeightA - rWeightB);
    rDiffPct := rDiff / rRatedT * 100.0;
ELSE
    rDiffPct := 0.0;
END_IF

(* 1) 待机：不起升时不判定，避免空吊具自重造成误报 *)
IF NOT bHoisting THEN
    nState := 0;
    bStop := FALSE;
    tmDiff(IN := FALSE, PT := T#2S);
    RETURN;
END_IF

(* 2) 单箱失锁优先：任一侧未锁而该侧又有自重以上载荷 → 立即判失锁 *)
IF (NOT bLockA) OR (NOT bLockB) THEN
    IF (rWeightA >= rSingleMinT) OR (rWeightB >= rSingleMinT) THEN
        nState := 3;
        bStop := TRUE;
        tmDiff(IN := FALSE, PT := T#2S);
        RETURN;
    END_IF
END_IF

(* 3) 超载：总重超额定 5% 即停（含吊具自重余量） *)
IF rTotalT > rRatedT * 1.05 THEN
    nState := 4;
    bStop := TRUE;
    tmDiff(IN := FALSE, PT := T#2S);
    RETURN;
END_IF

(* 4) 偏载：需持续 2s 确认，防止称重跳变误停 *)
IF rDiffPct > rDiffLimitPct THEN
    tmDiff(IN := TRUE, PT := T#2S);
ELSE
    tmDiff(IN := FALSE, PT := T#2S);
END_IF

IF tmDiff.Q THEN
    nState := 2;
    bStop := TRUE;
ELSE
    nState := 1;
    bStop := FALSE;
END_IF

END_FUNCTION_BLOCK
