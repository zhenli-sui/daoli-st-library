(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BinReplenishTrigger
 * 类型 (Type)           : FB（消耗速率 + 提前期推算）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 线边料箱补货触发：用「当前余量 + 实测消耗速率 + 补货提前期」算出
 *                         补货点与耗尽时间，速率不足时用安全库存兜底。补货点设死的后果
 *                         两头都难看：设低了，拣货员走到箱前发现空箱、整单回退；设高了，
 *                         线边全是被半箱料占着的周转箱，通道堵死。速率必须在线学。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据库存补货点（reorder point）经典模型
 *                         ROP = 需求速率 × 提前期 + 安全库存，与 GB/T 18354 仓储作业术语；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数运算，
 *                         速率与提前期为 0 时已分别保护。
 * 接口约定 (Contract)   : 消耗速率用一阶平滑（rAlpha），首次调用直接取瞬时速率；
 *                         bConsumed 脉冲表示取走一件（用于瞬时速率估算，可选）；
 *                         补货点 = 速率×提前期 + 安全库存，且不低于 nMinTrigger；
 *                         bReorder 在余量低于补货点时置位，bReplenished 上升沿清除。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] rStock       : REAL ｜ 当前余量（件）
// [IN   ] rUsagePerHr  : REAL ｜ 上层统计的瞬时消耗速率（件/小时）
// [IN   ] rLeadHours   : REAL ｜ 补货提前期（小时，含配送与上架）
// [IN   ] rSafetyStock : REAL ｜ 安全库存（件）
// [IN   ] nMinTrigger  : INT ｜ 补货点下限（件），防止速率估偏导致补货点过低
// [IN   ] rAlpha       : REAL ｜ 速率平滑权重（0.05~0.5）
// [IN   ] bReplenished : BOOL ｜ 补货完成脉冲（清除触发位）
// [OUT  ] bReorder     : BOOL ｜ 需要补货
// [OUT  ] rReorderPoint: REAL ｜ 计算出的补货点
// [OUT  ] rHoursToEmpty: REAL ｜ 预计耗尽小时数（速率 0 时为 -1）
// [OUT  ] rUsageAvg    : REAL ｜ 平滑后速率
// [OUT  ] bLowStock    : BOOL ｜ 已低于安全库存（紧急）
// 调用示例 / usage: fbBin(bEn := TRUE, rStock := rBinQty, rUsagePerHr := rUseRate,
//   rLeadHours := 1.5, rSafetyStock := 20.0, nMinTrigger := 30, rAlpha := 0.2,
//   bReplenished := bRefilled); IF fbBin.bReorder THEN bCallReplenish := TRUE; END_IF
// 扫描周期 / scan:  每周期或每分钟调用均可；rUsagePerHr 建议由上层按 10 分钟窗口折算
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BinReplenishTrigger
VAR_INPUT
    bEn          : BOOL;
    rStock       : REAL;
    rUsagePerHr  : REAL;
    rLeadHours   : REAL;
    rSafetyStock : REAL;
    nMinTrigger  : INT;
    rAlpha       : REAL;
    bReplenished : BOOL;
END_VAR
VAR_OUTPUT
    bReorder      : BOOL;
    rReorderPoint : REAL;
    rHoursToEmpty : REAL;
    rUsageAvg     : REAL;
    bLowStock     : BOOL;
END_VAR
VAR
    rA      : REAL;
    rIn     : REAL;
    rPt     : REAL;
    rMin    : REAL;
    bFirst  : BOOL;
    bPrevRp : BOOL;
END_VAR

rReorderPoint := 0.0;
rHoursToEmpty := -1.0;
bLowStock := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

rIn := rUsagePerHr;
IF rIn < 0.0 THEN
    rIn := 0.0;
END_IF;

rA := rAlpha;
IF rA < 0.05 THEN
    rA := 0.05;
END_IF;
IF rA > 0.5 THEN
    rA := 0.5;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    rUsageAvg := rIn;
    bPrevRp := bReplenished;
END_IF;

rUsageAvg := rUsageAvg + rA * (rIn - rUsageAvg);

IF rLeadHours < 0.0 THEN
    rPt := rSafetyStock;
ELSE
    rPt := rUsageAvg * rLeadHours + rSafetyStock;
END_IF;
rMin := INT_TO_REAL(nMinTrigger);
IF rPt < rMin THEN
    rPt := rMin;
END_IF;
rReorderPoint := rPt;

IF rUsageAvg > 0.0 THEN
    rHoursToEmpty := rStock / rUsageAvg;
    IF rHoursToEmpty < 0.0 THEN
        rHoursToEmpty := 0.0;
    END_IF;
END_IF;

IF rStock <= rSafetyStock THEN
    bLowStock := TRUE;
END_IF;

(* 补货完成：清触发位（用上升沿，避免长期为 TRUE 时反复清） *)
IF bReplenished AND NOT bPrevRp THEN
    bReorder := FALSE;
END_IF;
bPrevRp := bReplenished;

IF bLowStock OR (rStock <= rPt) THEN
    bReorder := TRUE;
END_IF;

END_FUNCTION_BLOCK
