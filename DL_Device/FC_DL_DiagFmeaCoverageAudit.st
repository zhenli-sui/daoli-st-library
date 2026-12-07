(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFmeaCoverageAudit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（FMEA 诊断覆盖率审计）
 * 功能 (Function)       :
 *   FMEA 高危项与「现有诊断手段」的覆盖率审计：按 RPN 从高到低看，哪些高风险失效模式
 *   至今没有任何在线诊断或报警承接。输出覆盖率、最高 RPN 的未覆盖项序号。
 *   审计的目的不是算一个百分比，而是把「写了 FMEA 但没人管」的那几行揪出来——
 *   这类条目在审核时最致命：客户一问「这条你怎么监测的」，答不上来就整份 FMEA 失去可信度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60812 FMEA 标准（RPN 与
 *                         措施跟踪）、IATF 16949 第 6.1.2 节（风险应对与有效性）、
 *                         IEC 61508-7 表 A.4（诊断覆盖率与可检测性）；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : aRpn[0..9] 为风险顺序数，aCovered 为该项是否已有诊断承接；
 *                         RPN >= rHighRpn 视为高危项，只统计高危项的覆盖率（低危项不覆盖可接受）；
 *                         输出最该补的那一项索引（RPN 最高且未覆盖），无则 -1
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   nHigh      = Σ(RPN_i >= rHighRpn)
//   nHighCov   = Σ(RPN_i >= rHighRpn 且 covered_i)
//   covPct     = nHighCov / nHigh * 100
//   判据：covPct >= 90 → 可接受；70~90 → 补缺口；< 70 → 不可接受
// 调用示例 / usage:
//   rCov := FC_DL_DiagFmeaCoverageAudit(aRpn := aRpn, aCovered := aCov,
//           rHighRpn := 100.0, rCoveragePct => rC, nHighCount => nH,
//           nGapIdx => nGap, nVerdict => nV);
// 扫描周期 / 按需（FMEA 评审周期或工艺变更后）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DiagFmeaCoverageAudit : REAL
VAR_INPUT
    aRpn     : ARRAY[0..9] OF REAL;   // 各失效模式 RPN
    aCovered : ARRAY[0..9] OF BOOL;   // 是否已有诊断/报警承接
    rHighRpn : REAL;                  // 高危门限（典型 100）
END_VAR
VAR_OUTPUT
    rCoveragePct : REAL;  // 高危项覆盖率 [%]
    nHighCount   : INT;   // 高危项数目
    nGapIdx      : INT;   // 最该补的项索引，-1 = 无缺口
    nGapCount    : INT;   // 未覆盖的高危项数
    nVerdict     : INT;   // 0 不可接受 ｜ 1 补缺口 ｜ 2 可接受
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_OK  : REAL := 90.0;
    DL_MID : REAL := 70.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    i       : INT;
    nHigh   : INT;
    nCov    : INT;
    rMaxRpn : REAL;
END_VAR

// 段 1｜预置
rCoveragePct := 0.0;
nHighCount := 0;
nGapIdx := -1;
nGapCount := 0;
nVerdict := 0;
nHigh := 0;
nCov := 0;
rMaxRpn := 0.0;

// 段 2｜高危项扫描
FOR i := 0 TO 9 DO
    IF aRpn[i] >= rHighRpn THEN
        nHigh := nHigh + 1;
        IF aCovered[i] THEN
            nCov := nCov + 1;
        ELSE
            nGapCount := nGapCount + 1;
            // 缺口里挑 RPN 最高的（同 RPN 取靠前者）
            IF (nGapIdx < 0) OR (aRpn[i] > rMaxRpn) THEN
                rMaxRpn := aRpn[i];
                nGapIdx := i;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

nHighCount := nHigh;

// 段 3｜覆盖率与结论（无高危项时视为可接受，但要显式置 100）
IF nHigh > 0 THEN
    rCoveragePct := INT_TO_REAL(nCov) / INT_TO_REAL(nHigh) * DL_100;
    IF rCoveragePct >= DL_OK THEN
        nVerdict := 2;
    ELSIF rCoveragePct >= DL_MID THEN
        nVerdict := 1;
    ELSE
        nVerdict := 0;
    END_IF;
ELSE
    rCoveragePct := DL_100;
    nVerdict := 2;
END_IF;

FC_DL_DiagFmeaCoverageAudit := rCoveragePct;
END_FUNCTION
