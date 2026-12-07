(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvMpptWindowCheck
 * 类型 (Type)           : FC（MPPT 工作点合理性检查）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 逆变器报上来的 Vmpp 应落在 [0.65, 0.92]·Voc 区间；落在
 *                         区间外说明要么 MPPT 跑飞（追到局部峰），要么 Voc 基准
 *                         错了。本件再用"功率对电压的斜率符号"做交叉验证：
 *                         若电压升高而功率也在升高，说明还停在曲线左侧山坡上，
 *                         根本没到峰。
 *                         现场价值：MPPT 卡在局部峰是"发电量莫名少 8%~15%"的
 *                         典型原因，单看电压发现不了，必须看斜率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NB/T 32004（MPPT 效率与
 *                         工作点要求）与 IEC 61724-1 组串级数据分析方法独立实现；
 *                         未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 斜率用"前一采样点"做差分，采样间隔须稳定（建议 1~5s）；
 *                         电压变化 <1V 时判斜率不可用，不下结论（防除零放大噪声）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVmpp     : REAL ｜ 当前 MPPT 电压（V）
// [IN   ] rVoc      : REAL ｜ 参考开路电压（V，按温度修正）
// [IN   ] rPmpp     : REAL ｜ 当前直流功率（kW）
// [IN   ] rVprev    : REAL ｜ 上一采样点电压（V）
// [IN   ] rPprev    : REAL ｜ 上一采样点功率（kW）
// [OUT  ] bInWindow : BOOL ｜ 电压落在合理窗口
// [OUT  ] bLeftSlope: BOOL ｜ 功率随电压上升（还在左侧山坡，未到峰）
// [OUT  ] bToohigh  : BOOL ｜ 电压过高（接近 Voc，可能追踪失败或采样异常）
// [OUT  ] rSlopeKwV : REAL ｜ dP/dV 估算（kW/V），不可用时给 0
// [OUT  ] bValid    : BOOL ｜ 入参可用于判定
// 调用示例 / usage: FC_DL_PvMpptWindowCheck(rVmpp := rV, rVoc := rVocRef,
//   rPmpp := rP, rVprev := rVOld, rPprev := rPOld,
//   bInWindow => bWin, bLeftSlope => bLeft, bToohigh => bHigh,
//   rSlopeKwV => rSl, bValid => bOk);
//   IF bOk AND bLeft THEN 报"MPPT 疑似卡在局部峰" END_IF
// 扫描周期 / scan:   纯函数；每采样点调用一次，需与上一采样点配对（调用方保存）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvMpptWindowCheck : INT
VAR_INPUT
    rVmpp  : REAL;
    rVoc   : REAL;
    rPmpp  : REAL;
    rVprev : REAL;
    rPprev : REAL;
END_VAR
VAR_OUTPUT
    bInWindow : BOOL;
    bLeftSlope: BOOL;
    bToohigh  : BOOL;
    rSlopeKwV : REAL;
    bValid    : BOOL;
END_VAR
VAR
    rRatio : REAL;
    rDv    : REAL;
    rDp    : REAL;
END_VAR

FC_DL_PvMpptWindowCheck := 0;
bInWindow := FALSE;
bLeftSlope := FALSE;
bToohigh := FALSE;
rSlopeKwV := 0.0;
bValid := FALSE;

IF (rVoc > 10.0) AND (rVmpp > 0.0) THEN
    bValid := TRUE;
    rRatio := rVmpp / rVoc;

    IF (rRatio >= 0.65) AND (rRatio <= 0.92) THEN
        bInWindow := TRUE;
    END_IF
    IF rRatio > 0.95 THEN
        bToohigh := TRUE;
    END_IF

    (* 斜率交叉验证：电压变化太小时不判（否则噪声被放大成"还在爬坡"） *)
    rDv := rVmpp - rVprev;
    rDp := rPmpp - rPprev;
    IF ABS(rDv) >= 1.0 THEN
        rSlopeKwV := rDp / rDv;
        IF (rSlopeKwV > 0.0) AND (rDp > 0.0) THEN
            bLeftSlope := TRUE;
        END_IF
    ELSE
        rSlopeKwV := 0.0;
    END_IF
END_IF

END_FUNCTION
