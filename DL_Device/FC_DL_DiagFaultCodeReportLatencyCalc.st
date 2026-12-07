(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFaultCodeReportLatencyCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（故障上报时延）
 * 功能 (Function)       :
 *   故障「检测到」与「上报到上位机」之间的时延统计与链路判定：
 *   给出最近 8 次的时延、均值、最大值、超预算次数，并判定是否属于链路性问题。
 *   为什么值得单独一件：设备本体的故障码是对的，但经过现场总线、网关、OPC 三层之后
 *   晚了 20 秒才到监控，值班员看到的「当时」其实早就过去了，追因全部对不上。
 *   时延统计是唯一能把「总线下不来/网关排队」和「设备真的响应慢」分开的证据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62439（工业通信网络的
 *                         恢复时间与传输时延指标）、IEC 61784-2 实时以太网性能指标、
 *                         OPC UA Part 4（订阅发布时延的语义）；判据阈值自定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 DWORD/REAL 运算
 * 接口约定 (Contract)   : 时间戳为同一毫秒计数（跨设备时要求已对时，否则本判据无意义）；
 *                         时延按「上报时刻 - 检测时刻」，差值 > 2^31 视为回绕并跳过该样本；
 *                         平均值只用有效样本；超预算比例 >= 25% 判链路可疑
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   lat_i = (reportTs - detectTs) [ms]，回绕样本剔除
//   avg / max / over = 有效样本的均值、最大值、超预算个数
//   ratio = over / valid
//   判据：max > 3×budget 或 ratio >= 0.25 → 链路可疑
// 调用示例 / usage:
//   nLv := FC_DL_DiagFaultCodeReportLatencyCalc(aDetectTsMs := aDet, aReportTsMs := aRep,
//           rBudgetMs := 500.0, rAvgMs => rAvg, rMaxMs => rMax, nOver => nOv,
//           bLinkSuspect => bLS, nLevel => nLv);
// 扫描周期 / 1 s（每次收到一批故障码后调用一次，样本由调用方滚存）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFaultCodeReportLatencyCalc : INT
VAR_INPUT
    aDetectTsMs : ARRAY[0..7] OF DWORD;  // 检测时刻 [ms]
    aReportTsMs : ARRAY[0..7] OF DWORD;  // 上报时刻 [ms]
    rBudgetMs   : REAL;                  // 允许时延 [ms]
END_VAR
VAR_OUTPUT
    rAvgMs       : REAL;  // 平均时延 [ms]
    rMaxMs       : REAL;  // 最大时延 [ms]
    nOverCount   : INT;   // 超预算样本数
    nValidCount  : INT;   // 有效样本数
    bLinkSuspect : BOOL;  // TRUE = 判为链路性问题
    nLevel       : INT;   // 0 正常 ｜ 1 关注 ｜ 2 链路可疑
END_VAR
VAR CONSTANT
    DL_HALF : DWORD := 16#80000000;
    DL_3    : REAL := 3.0;
    DL_R    : REAL := 0.25;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    i     : INT;
    dwD   : DWORD;
    rD    : REAL;
    rSum  : REAL;
END_VAR

// 段 1｜预置
rAvgMs := 0.0;
rMaxMs := 0.0;
nOverCount := 0;
nValidCount := 0;
bLinkSuspect := FALSE;
nLevel := 0;
rSum := 0.0;

// 段 2｜逐样本（回绕或倒序样本剔除，不参与统计）
FOR i := 0 TO 7 DO
    dwD := aReportTsMs[i] - aDetectTsMs[i];
    IF (dwD > 16#00000000) AND (dwD < DL_HALF) THEN
        rD := DWORD_TO_REAL(dwD);
        nValidCount := nValidCount + 1;
        rSum := rSum + rD;
        IF rD > rMaxMs THEN
            rMaxMs := rD;
        END_IF;
        IF rD > rBudgetMs THEN
            nOverCount := nOverCount + 1;
        END_IF;
    END_IF;
END_FOR;

// 段 3｜均值与判据
IF nValidCount > 0 THEN
    rAvgMs := rSum / INT_TO_REAL(nValidCount);
    IF (rMaxMs > (DL_3 * rBudgetMs)) OR
       ((INT_TO_REAL(nOverCount) / INT_TO_REAL(nValidCount)) >= DL_R) THEN
        bLinkSuspect := TRUE;
        nLevel := 2;
    ELSIF nOverCount > 0 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_DiagFaultCodeReportLatencyCalc := nLevel;
END_FUNCTION
