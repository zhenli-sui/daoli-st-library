(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PharmaGranulationEndpoint
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   高速制粒终点判定：用搅拌扭矩（或电流）曲线在一段时间窗内的线性回归斜率
 *   作为判据，斜率进入平台区并保持一段时间即判终点。
 *   不用"扭矩达到某绝对值"判终点：同配方不同批的起始基数差 10~20%，绝对值门限
 *   要么永远不触发，要么第一批就误触发。斜率反映的是"颗粒是否还在长大"，与基数无关。
 *   过湿（overwet）单独判：扭矩上升过快且未出现平台，继续加液就是结块，必须单独报警
 *   而不是等终点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《Pharmaceutical Dosage Forms: Tablets》第 3 版 第 1 卷 第 6 章
 *                         （高剪切制粒终点检测）、NIR/扭矩法的工艺放大
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 窗口样本上限 16 个；斜率单位 [%/min]（扭矩按 % 输入），不足 4 个样本不判
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rTorque     搅拌扭矩/电流 [%]
//   rDt         采样间隔 [s]
//   nWin        回归窗口样本数 [4..16]
//   rSlopeTh    平台判据：斜率绝对值上限 [%/min]，典型 2.0
//   rHoldS      判据需持续的时间 [s]，典型 30
//   rOverWetTh  过湿门限：单窗口扭矩增幅 [%] 超此值报警，典型 25
//   bStart      制粒开始（上升沿清空历史）；bReset 清全部状态
// 计算口径 / formula:
//   最小二乘斜率 b = Σ(tᵢ-t̄)(yᵢ-ȳ)/Σ(tᵢ-t̄)²，t 以秒计，b×60 得 %/min
//   bEndPoint = 窗口满 且 |斜率|<=rSlopeTh 且 持续>=rHoldS
// 调用示例 / usage:
//   fbG(rTorque := rImpeller, rDt := 0.5, nWin := 8, rSlopeTh := 2.0,
//       rHoldS := 30.0, rOverWetTh := 25.0, bStart := bBatchStart,
//       rSlopePerMin => rSl, bEndPoint => bEnd, bOverWet => bOW);
// 扫描周期 / 0.5 s（制粒过程 5~15 min）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PharmaGranulationEndpoint
VAR_INPUT
    rTorque    : REAL;
    rDt        : REAL;
    nWin       : INT;
    rSlopeTh   : REAL;
    rHoldS     : REAL;
    rOverWetTh : REAL;
    bStart     : BOOL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    rSlopePerMin : REAL;   // 回归斜率 [%/min]
    rTorqueRise  : REAL;   // 窗口内扭矩增幅 [%]
    nSamples     : INT;    // 已入窗样本数
    bEndPoint    : BOOL;   // 到达终点
    bOverWet     : BOOL;   // 过湿风险
    bReady       : BOOL;   // 已有足够样本可判
END_VAR
VAR
    aY     : ARRAY[1..16] OF REAL;
    nCnt   : INT;
    nPos   : INT;
    nN     : INT;
    nI     : INT;
    rSumT  : REAL;
    rSumY  : REAL;
    rSumTT : REAL;
    rSumTY : REAL;
    rT     : REAL;
    rTb    : REAL;
    rYb    : REAL;
    rDen   : REAL;
    rB     : REAL;
    bPrevStart : BOOL;
    rHold  : REAL;
    rMinY  : REAL;
    rMaxY  : REAL;
    bInit  : BOOL;
END_VAR

IF bReset OR (NOT bInit) THEN
    nCnt := 0;
    nPos := 1;
    rHold := 0.0;
    bEndPoint := FALSE;
    bOverWet := FALSE;
    bInit := TRUE;
    bPrevStart := FALSE;
    FOR nI := 1 TO 16 DO
        aY[nI] := 0.0;
    END_FOR;
END_IF;

// 段 1｜开始制粒：清历史（上一批的曲线不能带进来）
IF bStart AND (NOT bPrevStart) THEN
    nCnt := 0;
    nPos := 1;
    rHold := 0.0;
    bEndPoint := FALSE;
    bOverWet := FALSE;
END_IF;
bPrevStart := bStart;

// 段 2｜入窗（环形，容量 16）
nN := nWin;
IF nN < 4 THEN
    nN := 4;
END_IF;
IF nN > 16 THEN
    nN := 16;
END_IF;

aY[nPos] := rTorque;
nPos := nPos + 1;
IF nPos > nN THEN
    nPos := 1;
END_IF;
IF nCnt < nN THEN
    nCnt := nCnt + 1;
END_IF;
nSamples := nCnt;

// 段 3｜最小二乘斜率（t 为相对秒数，等间隔时 t̄=(n-1)Δt/2）
bReady := (nCnt >= 4) AND (rDt > 0.0);
rSlopePerMin := 0.0;
rTorqueRise := 0.0;

IF bReady THEN
    rSumT := 0.0;
    rSumY := 0.0;
    rSumTT := 0.0;
    rSumTY := 0.0;
    rMinY := aY[1];
    rMaxY := aY[1];
    FOR nI := 1 TO nCnt DO
        rT := INT_TO_REAL(nI - 1) * rDt;
        rSumT := rSumT + rT;
        rSumY := rSumY + aY[nI];
        rSumTT := rSumTT + rT * rT;
        rSumTY := rSumTY + rT * aY[nI];
        IF aY[nI] < rMinY THEN
            rMinY := aY[nI];
        END_IF;
        IF aY[nI] > rMaxY THEN
            rMaxY := aY[nI];
        END_IF;
    END_FOR;
    rTb := rSumT / INT_TO_REAL(nCnt);
    rYb := rSumY / INT_TO_REAL(nCnt);
    rDen := rSumTT - INT_TO_REAL(nCnt) * rTb * rTb;
    IF rDen > 1.0E-9 THEN
        rB := (rSumTY - INT_TO_REAL(nCnt) * rTb * rYb) / rDen;
        rSlopePerMin := rB * 60.0;
    END_IF;
    rTorqueRise := rMaxY - rMinY;

    // 段 4｜过湿优先判：上升快且已超门限，不等平台
    IF rTorqueRise > rOverWetTh THEN
        bOverWet := TRUE;
    END_IF;

    // 段 5｜平台保持计时
    IF (ABS(rSlopePerMin) <= rSlopeTh) AND (NOT bOverWet) THEN
        rHold := rHold + rDt;
    ELSE
        rHold := 0.0;
    END_IF;
    IF (rHold >= rHoldS) AND (rHoldS > 0.0) THEN
        bEndPoint := TRUE;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
