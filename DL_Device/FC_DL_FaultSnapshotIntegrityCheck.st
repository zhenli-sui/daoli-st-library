(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultSnapshotIntegrityCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（故障证据可信度）
 * 功能 (Function)       :
 *   故障快照（冻结帧/SOE 记录）的完整性自检：通道数够不够、时间戳是否单调、
 *   值是否在量程内、有无越界哨兵值。目的是防止「拿一份坏证据做归因」——
 *   现场最常见的误判是快照里混进了未刷新通道的 0 值，最后把 0 当成了真实读数。
 *   输出可信等级，等级不够就不应该让诊断结论自动流转到工单。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（快照数据一致性要求）、
 *                         IEC 62682 附录（事件记录完整性与时间戳质量）、
 *                         IEEE C37.111 COMTRADE（通道数/采样率/时间基准的元数据校验）；
 *                         校验项自定，未复制任何实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/DWORD 运算
 * 接口约定 (Contract)   : aValue 固定 8 通道（与冻结帧件一致）；rLo/rHi 为该通道的量程，
 *                         值落在此区间外计一项越界；哨兵值按 |v| > 1.0E20 识别（NaN/Inf 代理）；
 *                         时间戳为 ms 计数，回绕时（差值 > 2^31）按「已回绕」而不是「逆序」处理
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   cCh    : 有效通道数（值在量程内且非哨兵）
//   pct    = cCh / nExpect * 100
//   tsOk   : dwTsNow - dwTsPrev 在 (0, 2^31) 视为单调（含 32 位回绕）
//   nIssue bit0 通道不足 ｜ bit1 时间戳异常 ｜ bit2 存在越界 ｜ bit3 存在哨兵值
//   trust  : 3 = 无 issue 且 pct=100 ｜ 2 = 仅 bit2/bit3（数据可用但需标注）
//            1 = 通道不足 ｜ 0 = 时间戳异常（先后关系不可信，整帧不可用）
// 调用示例 / usage:
//   nTrust := FC_DL_FaultSnapshotIntegrityCheck(aValue := aFF, nExpect := 8,
//               rLo := -50.0, rHi := 250.0, dwTsPrev := dwT0, dwTsNow := dwT1,
//               nValidCh => nCh, rCompletenessPct => rPct, nIssueMask => nIss,
//               nTrustLevel => nTrust);
// 扫描周期 / 随快照产生（每产生一帧校验一次，不周期执行）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FaultSnapshotIntegrityCheck : INT
VAR_INPUT
    aValue  : ARRAY[0..7] OF REAL;  // 快照 8 通道
    nExpect : INT;                  // 应有通道数
    rLo     : REAL;                 // 量程下限
    rHi     : REAL;                 // 量程上限
    dwTsPrev: DWORD;                // 上一帧时间戳 [ms]
    dwTsNow : DWORD;                // 本帧时间戳 [ms]
END_VAR
VAR_OUTPUT
    nValidCh        : INT;    // 有效通道数
    rCompletenessPct: REAL;   // 完整度 [%]
    nIssueMask      : INT;    // 问题位图，见头注
    nTrustLevel     : INT;    // 0~3 可信等级
END_VAR
VAR CONSTANT
    DL_100   : REAL := 100.0;
    DL_SENT  : REAL := 1.0E20;      // 哨兵识别阈
    DL_HALF  : DWORD := 16#80000000; // 2^31，回绕判据
END_VAR
VAR
    i        : INT;
    bRange   : BOOL;
    bSent    : BOOL;
    dwDiff   : DWORD;
    bTsOk    : BOOL;
END_VAR

// 段 1｜预置
nValidCh := 0;
rCompletenessPct := 0.0;
nIssueMask := 0;
nTrustLevel := 0;
bRange := FALSE;
bSent := FALSE;

// 段 2｜逐通道校验（越界与哨兵分别记，因为处置方式不同）
FOR i := 0 TO 7 DO
    IF ABS(aValue[i]) > DL_SENT THEN
        bSent := TRUE;
    ELSIF (aValue[i] >= rLo) AND (aValue[i] <= rHi) THEN
        nValidCh := nValidCh + 1;
    ELSE
        bRange := TRUE;
    END_IF;
END_FOR;

IF nExpect > 0 THEN
    rCompletenessPct := INT_TO_REAL(nValidCh) / INT_TO_REAL(nExpect) * DL_100;
    IF rCompletenessPct > DL_100 THEN
        rCompletenessPct := DL_100;
    END_IF;
    IF nValidCh < nExpect THEN
        nIssueMask := nIssueMask OR 1;
    END_IF;
ELSE
    rCompletenessPct := 0.0;
    nIssueMask := nIssueMask OR 1;
END_IF;

// 段 3｜时间戳单调性（含 32 位回绕：差值落在 (0, 2^31) 即视为前进）
dwDiff := dwTsNow - dwTsPrev;
bTsOk := (dwDiff > 16#00000000) AND (dwDiff < DL_HALF);
IF NOT bTsOk THEN
    nIssueMask := nIssueMask OR 2;
END_IF;
IF bRange THEN
    nIssueMask := nIssueMask OR 4;
END_IF;
IF bSent THEN
    nIssueMask := nIssueMask OR 8;
END_IF;

// 段 4｜可信等级（时间戳坏了整帧不可用，优先级最高）
IF (nIssueMask AND 2) <> 0 THEN
    nTrustLevel := 0;
ELSIF (nIssueMask AND 1) <> 0 THEN
    nTrustLevel := 1;
ELSIF (nIssueMask AND 12) <> 0 THEN
    nTrustLevel := 2;
ELSE
    nTrustLevel := 3;
END_IF;

FC_DL_FaultSnapshotIntegrityCheck := nTrustLevel;
END_FUNCTION
