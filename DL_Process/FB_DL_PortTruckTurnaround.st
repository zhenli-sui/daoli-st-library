(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PortTruckTurnaround
 * 类型 (Type)           : FB（港口：集卡在港周转时间统计，环形缓冲 + P90）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 闸口到堆场再出闸这段"在港时间"是集卡调度与闸口配置的
 *                         核心指标。用单次采样看会失真，用平均看会被少数超长样本
 *                         掩盖——行业惯例看 P90：90% 的车能在这个时间内完成，
 *                         超出的那一成才决定客户投诉。本件用 16 点环形缓冲保留
 *                         最近样本，每次采样（上升沿）入队，并按插入排序算均值、
 *                         P90 与最大值，同时统计超过目标时长的台数。
 *                         现场价值：拥堵能被量化成"P90 从 42 分钟变 58 分钟"，
 *                         而不是"感觉今天很堵"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据港口集卡在港时间
 *                         （truck turnaround time）统计惯例与 P90 分位数定义、
 *                         环形缓冲先进先出实现独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 采样在 bSample 上升沿触发，一次只入队一个样本（单位：分钟）。
 *                         样本数达 3 个才输出 P90（少于 3 个分位数无意义，bValid=FALSE）。
 *                         窗口固定为最近 16 个样本，滚动覆盖；bReset 清空窗口。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bSample    : BOOL ｜ 采样脉冲（上升沿入队，一个上升沿一个样本）
// [IN   ] rSampleMin : REAL ｜ 本次在港时间（分钟）
// [IN   ] rTargetMin : REAL ｜ 目标时长（分钟），建议 45.0
// [IN   ] bReset     : BOOL ｜ 清空窗口
// [OUT  ] rMeanMin   : REAL ｜ 均值（分钟）
// [OUT  ] rP90Min    : REAL ｜ P90（分钟）
// [OUT  ] rMaxMin    : REAL ｜ 最大值（分钟）
// [OUT  ] nSamples   : INT  ｜ 窗口内样本数 0~16
// [OUT  ] nOverTarget: INT  ｜ 窗口内超过目标时长的样本数
// [OUT  ] bValid     : BOOL ｜ 样本数足够（≥3）才为 TRUE
// 调用示例 / usage: fbTt(bSample := bTruckOut, rSampleMin := rStayMin,
//     rTargetMin := 45.0, bReset := bShiftReset);
//   看板显示：P90 = fbTt.rP90Min 分钟，超时台数 fbTt.nOverTarget
// 扫描周期 / scan:   有状态（环形缓冲 + 边沿记忆）；每周期调用，采样事件驱动
// 运行环境 / env:   IEC 61131-3 标准 ST；数组与插入排序，16 点规模耗时可忽略，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PortTruckTurnaround
VAR_INPUT
    bSample    : BOOL;
    rSampleMin : REAL;
    rTargetMin : REAL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    rMeanMin    : REAL;
    rP90Min     : REAL;
    rMaxMin     : REAL;
    nSamples    : INT;
    nOverTarget : INT;
    bValid      : BOOL;
END_VAR
VAR
    aBuf    : ARRAY[0..15] OF REAL;
    aSort   : ARRAY[0..15] OF REAL;
    nHead   : INT;
    nCount  : INT;
    bPrev   : BOOL;
    i       : INT;
    j       : INT;
    rTmp    : REAL;
    rSum    : REAL;
    nIdx    : INT;
END_VAR

(* 1) 复位 *)
IF bReset THEN
    FOR i := 0 TO 15 DO
        aBuf[i] := 0.0;
    END_FOR
    nHead := 0;
    nCount := 0;
    bPrev := bSample;
    rMeanMin := 0.0;
    rP90Min := 0.0;
    rMaxMin := 0.0;
    nSamples := 0;
    nOverTarget := 0;
    bValid := FALSE;
    RETURN;
END_IF

(* 2) 上升沿入队（滚动覆盖，窗口恒定 16） *)
IF bSample AND NOT bPrev THEN
    IF rSampleMin > 0.0 THEN
        aBuf[nHead] := rSampleMin;
        nHead := nHead + 1;
        IF nHead >= 16 THEN
            nHead := 0;
        END_IF
        IF nCount < 16 THEN
            nCount := nCount + 1;
        END_IF
    END_IF
END_IF
bPrev := bSample;

nSamples := nCount;
IF nCount < 3 THEN
    (* 样本不足：明确不给分位数，不用 0 冒充 *)
    bValid := FALSE;
    rMeanMin := 0.0;
    rP90Min := 0.0;
    rMaxMin := 0.0;
    nOverTarget := 0;
    RETURN;
END_IF

(* 3) 拷贝到排序缓冲 *)
rSum := 0.0;
nOverTarget := 0;
FOR i := 0 TO nCount - 1 DO
    aSort[i] := aBuf[i];
    rSum := rSum + aBuf[i];
    IF (rTargetMin > 0.0) AND (aBuf[i] > rTargetMin) THEN
        nOverTarget := nOverTarget + 1;
    END_IF
END_FOR

(* 4) 插入排序（升序），16 点规模最坏 120 次比较 *)
FOR i := 1 TO nCount - 1 DO
    rTmp := aSort[i];
    j := i - 1;
    WHILE (j >= 0) AND (aSort[j] > rTmp) DO
        aSort[j + 1] := aSort[j];
        j := j - 1;
    END_WHILE
    aSort[j + 1] := rTmp;
END_FOR

(* 5) 均值 / 最大值 / P90（最近秩法：ceil(0.9·n) − 1，0 基） *)
rMeanMin := rSum / INT_TO_REAL(nCount);
rMaxMin := aSort[nCount - 1];

nIdx := (9 * nCount + 9) / 10;          (* ceil(0.9·n) 的整数形式 *)
IF nIdx < 1 THEN
    nIdx := 1;
END_IF
IF nIdx > nCount THEN
    nIdx := nCount;
END_IF
rP90Min := aSort[nIdx - 1];

bValid := TRUE;

END_FUNCTION_BLOCK
