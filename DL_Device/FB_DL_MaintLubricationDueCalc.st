(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintLubricationDueCalc
 * 类型 (Type)           : FB（润滑到期：运行小时 × 负载/环境系数折算）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 润滑周期按"运行小时"定是粗口径：同一台减速机在重载
 *                         粉尘环境与轻载洁净环境下，油脂劣化速度差 2~3 倍。本件
 *                         用"负载系数 × 环境系数"把实际运行小时折算成等效小时，
 *                         与基准周期比得出剩余时间与到期标志。系数由调用方按
 *                         实测（油温、粉尘、负载率）给定，本件不做主观打分。
 *                         现场价值：同一套基准周期可覆盖不同工况，既不过润滑
 *                         （浪费+散热变差）也不欠润滑（磨损）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据润滑周期按工况折算
 *                         （等效运行小时法）与设备润滑手册通用方法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 运行小时为累计值（调用方维护）。有效周期 = 基准周期
 *                         ÷ (负载系数 × 环境系数)，系数须在 0.2~3.0（越界判
 *                         整定错误，防止误设成 0 造成"永不润滑"）。
 *                         rUsedHoursSince 为上次润滑以来的**实际**小时数。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rUsedHoursSince : REAL ｜ 上次润滑以来的实际运行小时
// [IN   ] rIntervalBaseH  : REAL ｜ 基准润滑周期（h），如 2000
// [IN   ] rLoadFactor     : REAL ｜ 负载系数（0.2~3.0），重载取大
// [IN   ] rEnvFactor      : REAL ｜ 环境系数（0.2~3.0），粉尘/高温取大
// [IN   ] rWarnPct        : REAL ｜ 提前提醒阈值（%，剩余比例），建议 10
// [OUT  ] rEffIntervalH   : REAL ｜ 折算后有效周期（h）
// [OUT  ] rRemainH        : REAL ｜ 剩余可用小时（h，下限 0）
// [OUT  ] rUsedPct        : REAL ｜ 已用比例（%，可 >100）
// [OUT  ] bDue            : BOOL ｜ 已到期（已用 ≥100%）
// [OUT  ] bWarn           : BOOL ｜ 接近到期（剩余比例 ≤ rWarnPct）
// [OUT  ] bValid          : BOOL ｜ 入参可用
// 调用示例 / usage: fbLub(rUsedHoursSince := 1780.0, rIntervalBaseH := 2000.0,
//     rLoadFactor := 1.25, rEnvFactor := 1.40, rWarnPct := 10.0);
//   IF fbLub.bDue THEN 生成润滑工单 END_IF
// 扫描周期 / scan:   有状态（无内部计时，纯折算）；每小时或每班调用一次即可，
//                    也可每周期调用（计算量极小）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintLubricationDueCalc
VAR_INPUT
    rUsedHoursSince : REAL;
    rIntervalBaseH  : REAL;
    rLoadFactor     : REAL;
    rEnvFactor      : REAL;
    rWarnPct        : REAL;
END_VAR
VAR_OUTPUT
    rEffIntervalH : REAL;
    rRemainH      : REAL;
    rUsedPct      : REAL;
    bDue          : BOOL;
    bWarn         : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rK : REAL;
END_VAR

rEffIntervalH := 0.0;
rRemainH := 0.0;
rUsedPct := 0.0;
bDue := FALSE;
bWarn := FALSE;

bValid := (rUsedHoursSince >= 0.0) AND (rIntervalBaseH > 1.0)
          AND (rLoadFactor >= 0.2) AND (rLoadFactor <= 3.0)
          AND (rEnvFactor >= 0.2) AND (rEnvFactor <= 3.0)
          AND (rWarnPct >= 0.0) AND (rWarnPct < 100.0);

IF bValid THEN
    (* 1) 综合系数与折算周期 *)
    rK := rLoadFactor * rEnvFactor;
    rEffIntervalH := rIntervalBaseH / rK;

    (* 2) 已用比例（可超 100%，不截断，便于看出超期程度） *)
    rUsedPct := rUsedHoursSince / rEffIntervalH * 100.0;

    (* 3) 剩余小时（下限 0） *)
    rRemainH := rEffIntervalH - rUsedHoursSince;
    IF rRemainH < 0.0 THEN
        rRemainH := 0.0;
    END_IF

    (* 4) 到期与预警 *)
    IF rUsedPct >= 100.0 THEN
        bDue := TRUE;
        bWarn := TRUE;
    ELSIF (rRemainH / rEffIntervalH * 100.0) <= rWarnPct THEN
        bWarn := TRUE;
    END_IF
END_IF

END_FUNCTION_BLOCK
