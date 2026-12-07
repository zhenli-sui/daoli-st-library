(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmSequencePatternMine
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·报警治理
 * 功能 (Function)       :
 *   报警序列模式（n-gram）计数与频度判定：
 *      在最近的报警码序列里滑窗统计指定"模式串"的出现次数（可重叠、连续匹配）。
 *      用途是识别"固定因果链"：A→B→C 每次同现且间隔很短，说明 C 是 A 的下游后果，
 *      应在报警字典里给 C 挂抑制关系，而不是让操作员每次手工判三条。
 *      非连续的松散关联由 Jaccard 亲和件负责，本件只做严格相邻匹配。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 报警码序列（ARRAY[1..32] OF DINT）、有效长度、模式串、模式长度、统计窗口 h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aSeq             : ARRAY[1..32] OF DINT       ｜ 报警码序列
// [IN  ] nSeqLen          : INT                        ｜ 序列有效长度
// [IN  ] aPattern         : ARRAY[1..4] OF DINT        ｜ 模式串
// [IN  ] nPatLen          : INT                        ｜ 模式长度 2~4
// [IN  ] fWindowH         : REAL                       ｜ 统计窗口 h
// [OUT ] nMatchCount      : INT                        ｜ 匹配次数
// [OUT ] fRatePerH        : REAL                       ｜ 每小时频度
// [OUT ] bFrequent        : BOOL                       ｜ 高频（>3 次/h）
// [OUT ] bChainLikely     : BOOL                       ｜ 判为因果链（≥3 次且间隔连续）
// [LOC ] nCnt             : INT                        ｜ 匹配计数器
// [LOC ] i                : INT                        ｜ 外层滑窗下标
// [LOC ] j                : INT                        ｜ 内层模式下标
// [LOC ] bHit             : BOOL                       ｜ 当前位全部匹配
// [LOC ] bValid           : BOOL                       ｜ 参数合法性
// 计算口径 / formula: 滑窗逐位比较；count=Σ match；rate=count/winH；rate>3/h 判高频，count>=3 且 rate>=1 判因果链
// 调用示例 / usage:
//   bChain := FC_DL_AlarmSequencePatternMine(aSeq := aBuf, nSeqLen := 10,
//           aPattern := aPat, nPatLen := 3, fWindowH := 1.0, nMatchCount => nCnt,
//           fRatePerH => fRate);
//   // 期望输出: nMatchCount=3 fRatePerH=3.0 bChainLikely=True
// 扫描周期 / scan:  随报警事件或每班一次；纯函数，输入上一周期递推量，可放 500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmSequencePatternMine : BOOL
VAR_INPUT
    aSeq             : ARRAY[1..32] OF DINT      ;  // 报警码序列 / Alarm code sequence
    nSeqLen          : INT                       ;  // 序列有效长度 / Sequence length
    aPattern         : ARRAY[1..4] OF DINT       ;  // 模式串 / Pattern
    nPatLen          : INT                       ;  // 模式长度 2~4 / Pattern length
    fWindowH         : REAL                      ;  // 统计窗口 h / Observation window
END_VAR
VAR_OUTPUT
    nMatchCount      : INT                       ;  // 匹配次数 / Match count
    fRatePerH        : REAL                      ;  // 每小时频度 / Rate per hour
    bFrequent        : BOOL                      ;  // 高频（>3 次/h） / Frequent pattern
    bChainLikely     : BOOL                      ;  // 判为因果链（≥3 次且间隔连续） / Likely cause chain
END_VAR
VAR
    nCnt             : INT                       ;  // 匹配计数器 / Match counter
    i                : INT                       ;  // 外层滑窗下标 / Outer index
    j                : INT                       ;  // 内层模式下标 / Inner index
    bHit             : BOOL                      ;  // 当前位全部匹配 / Position matched
    bValid           : BOOL                      ;  // 参数合法性 / Parameters valid
END_VAR

nCnt := 0;
bValid := (nPatLen >= 1) AND (nPatLen <= 4) AND (nSeqLen >= nPatLen) AND (nSeqLen <= 32);

IF bValid THEN
    FOR i := 1 TO (nSeqLen - nPatLen + 1) DO
        bHit := TRUE;
        FOR j := 1 TO nPatLen DO
            IF aSeq[i + j - 1] <> aPattern[j] THEN
                bHit := FALSE;
            END_IF;
        END_FOR;
        IF bHit THEN nCnt := nCnt + 1; END_IF;
    END_FOR;
END_IF;

nMatchCount := nCnt;

IF fWindowH > 0.0 THEN
    fRatePerH := INT_TO_REAL(nCnt) / fWindowH;
ELSE
    fRatePerH := 0.0;
END_IF;

bFrequent := fRatePerH > 3.0;
bChainLikely := (nCnt >= 3) AND (fRatePerH >= 1.0);

FC_DL_AlarmSequencePatternMine := bChainLikely;

END_FUNCTION
