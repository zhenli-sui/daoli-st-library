(*==============================================================================
 * 组件名称 (Component)  : FB_DL_EnipConnectedSeqTrack
 * 类型 (Type)           : FB（有状态，需单实例）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   已连接报文序号（Sequence Count，16 位回绕）连续性判定：首帧、正常连号、重复帧、
 *   跳号、迟到帧五态分类。
 *   ① 判据不是相等判断，而是"差值模 65536"：65535 之后是 0，直接比大小会每 65536
 *      帧误报一次跳号；
 *   ② 差值 0 = 重复帧（重发或回环），差值 1 = 连号，差值 2..32767 = 跳号（真丢帧，
 *      需上层报警或清缓存），差值 ≥ 32768 = 迟到帧（旧帧，按重复处理，不能当新数据）；
 *   ③ 只在 bNewFrame 上升沿推进，同一次扫描内重复置位不会重复计数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 1 第 3-5.5.3 节（Sequence Count 与连接超时）、
 *                         Vol 2 第 2-6.6 节（已连接数据项前 2 字节序号）；回绕判据
 *                         依据 RFC 1982 序号算术（模 2^16 差值比较）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 DINT/BOOL
 * 接口约定 (Contract)   : 每连接一个实例；nSeq 取 0..65535，超界置 bBad 且不推进
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bNewFrame : BOOL ｜ 本扫描收到新帧（上升沿触发一次判定）
// [IN ] nSeq      : DINT ｜ 收到的序号 0..65535
// [OUT] bFirst    : BOOL ｜ 本帧为连接后首帧（无基准，跳过跳号判定）
// [OUT] bInOrder  : BOOL ｜ 与上一帧连号（差值 1）
// [OUT] bDuplicate: BOOL ｜ 重复帧（差值 0）
// [OUT] bGap      : BOOL ｜ 跳号（差值 2..32767，nGapCount = 差值-1）
// [OUT] bLate     : BOOL ｜ 迟到/旧帧（差值 ≥ 32768）
// [OUT] nExpected : DINT ｜ 期望的下一序号（0..65535）
// [OUT] nGapCount : DINT ｜ 本次跳号缺失帧数（非跳号时为 0）
// [OUT] nDropTotal: DINT ｜ 累计缺失帧数（连接生命周期内累加）
// [OUT] bBad      : BOOL ｜ 序号越界
// 计算口径 / formula: DIFF = (SEQ - LAST) MOD 65536；0 重复 / 1 连号 / 2..32767 跳号 / ≥32768 迟到
// 调用示例 / usage:
//   fbSeq(bNewFrame := bRxDone, nSeq := diSeq, bInOrder => bOk, bGap => bLost);
//   IF fbSeq.bGap THEN nDrop := fbSeq.nGapCount; END_IF;
// 扫描周期 / scan:  每扫描调用一次；内部保持 nLast/nDropTotal，需 OB1 周期调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；不依赖 R_TRIG 外部实例
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_EnipConnectedSeqTrack
VAR_INPUT
    bNewFrame : BOOL;     // 新帧标志 / New frame flag
    nSeq      : DINT;     // 序号 / Sequence count
END_VAR
VAR_OUTPUT
    bFirst    : BOOL;     // 首帧 / First frame
    bInOrder  : BOOL;     // 连号 / In order
    bDuplicate: BOOL;     // 重复 / Duplicate
    bGap      : BOOL;     // 跳号 / Gap
    bLate     : BOOL;     // 迟到 / Late
    nExpected : DINT;     // 期望序号 / Expected next
    nGapCount : DINT;     // 本次缺失 / Missing in this gap
    nDropTotal: DINT;     // 累计缺失 / Total missing
    bBad      : BOOL;     // 序号越界 / Bad sequence
END_VAR
VAR
    bPrev     : BOOL;     // 上周期新帧标志 / Previous flag
    bStarted  : BOOL;     // 已建立基准 / Baseline established
    nLast     : DINT;     // 上一序号 / Last sequence
    nDiff     : DINT;     // 模 65536 差值 / Modular difference
END_VAR
VAR CONSTANT
    DL_SEQ_MOD : DINT := 65536;   // 模数 / Modulus
    DL_HALF    : DINT := 32768;   // 半窗 / Half window
END_VAR

// 段 1｜默认清零：五态互斥，每个扫描周期重新判定
bFirst := FALSE; bInOrder := FALSE; bDuplicate := FALSE;
bGap := FALSE; bLate := FALSE; nGapCount := 0; bBad := FALSE;
nExpected := nLast;

// 段 2｜只在上升沿动作
IF bNewFrame AND NOT bPrev THEN
    bPrev := TRUE;

    // 段 2.1｜入参校验
    IF (nSeq < 0) OR (nSeq >= DL_SEQ_MOD) THEN
        bBad := TRUE;
        nExpected := nLast;
    ELSIF NOT bStarted THEN
        // 段 2.2｜首帧：建立基准，不做跳号判定
        bStarted := TRUE;
        bFirst := TRUE;
        nLast := nSeq;
        nExpected := (nSeq + 1) MOD DL_SEQ_MOD;
    ELSE
        // 段 2.3｜模 65536 差值分类
        nDiff := (nSeq - nLast + DL_SEQ_MOD) MOD DL_SEQ_MOD;
        IF nDiff = 0 THEN
            bDuplicate := TRUE;
        ELSIF nDiff = 1 THEN
            bInOrder := TRUE;
            nLast := nSeq;
        ELSIF nDiff < DL_HALF THEN
            bGap := TRUE;
            nGapCount := nDiff - 1;
            nDropTotal := nDropTotal + nGapCount;
            nLast := nSeq;
        ELSE
            bLate := TRUE;      // 旧帧：不推进基准，避免基准被拽回
        END_IF;
        nExpected := (nLast + 1) MOD DL_SEQ_MOD;
    END_IF;
ELSIF NOT bNewFrame THEN
    bPrev := FALSE;
END_IF;

// 段 3｜未建立基准时期望值无意义，输出 -1 让上层区分"还没收到"
IF NOT bStarted THEN
    nExpected := -1;
END_IF;
END_FUNCTION_BLOCK
