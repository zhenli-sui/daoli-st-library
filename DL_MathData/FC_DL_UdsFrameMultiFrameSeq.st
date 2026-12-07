(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdsFrameMultiFrameSeq
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   ISO-TP（ISO 15765-2）多帧：序号计算、帧数与流控帧需求：
 *      首帧（FF）只带 6 字节，其后每连续帧（CF）带 7 字节；
 *      序号 SN 在 1~15 之间循环，**0 不用**——所以 SN=((k−1) MOD 15)+1，
 *      写成 k MOD 16 会在第 16 帧给出 0，从站直接丢帧。
 *      块大小 BS>0 时每发 BS 个 CF 需等一次流控帧，缺帧表现为"刷写到大文件必挂"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 当前 CF 序号（1 起）、总字节数、块大小、STmin ms；输出 SN、总帧数、所需流控次数
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nFrameIndex      : INT                        ｜ 连续帧序号（1 起）
// [IN  ] nTotalLen        : INT                        ｜ 报文总字节数
// [IN  ] nBlockSize       : INT                        ｜ 块大小 BS（0 不限）
// [IN  ] nStMinMs         : INT                        ｜ 最小间隔 STmin ms
// [OUT ] nSeqNo           : INT                        ｜ 本帧序号 1~15
// [OUT ] nFrameCount      : INT                        ｜ 总帧数（含首帧）
// [OUT ] nFcNeeded        : INT                        ｜ 需流控帧次数
// [OUT ] bSnWrap          : BOOL                       ｜ 本帧序号回绕到 1
// [OUT ] bLenExceed       : BOOL                       ｜ 超单次传输上限（4095）
// [LOC ] nRemain          : INT                        ｜ 首帧之后的剩余字节
// [LOC ] nCf              : INT                        ｜ 连续帧数
// 计算口径 / formula: SN=((k−1) MOD 15)+1；帧数=1+ceil((L−6)/7)；FC 次数=ceil((帧数−1)/BS)（BS>0）
// 调用示例 / usage:
//   bOk := FC_DL_UdsFrameMultiFrameSeq(nFrameIndex := 18, nTotalLen := 40,
//           nBlockSize := 0, nStMinMs := 0, nSeqNo => nSn, nFrameCount => nFc,
//           nFcNeeded => nFcn);
//   // 期望输出: nSeqNo=3 nFrameCount=6 nFcNeeded=0
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UdsFrameMultiFrameSeq : BOOL
VAR_INPUT
    nFrameIndex      : INT                       ;  // 连续帧序号（1 起） / Consecutive frame index
    nTotalLen        : INT                       ;  // 报文总字节数 / Total payload bytes
    nBlockSize       : INT                       ;  // 块大小 BS（0 不限） / Block size
    nStMinMs         : INT                       ;  // 最小间隔 STmin ms / Separation time
END_VAR
VAR_OUTPUT
    nSeqNo           : INT                       ;  // 本帧序号 1~15 / Sequence number
    nFrameCount      : INT                       ;  // 总帧数（含首帧） / Total frame count
    nFcNeeded        : INT                       ;  // 需流控帧次数 / Flow control count
    bSnWrap          : BOOL                      ;  // 本帧序号回绕到 1 / Sequence wrapped
    bLenExceed       : BOOL                      ;  // 超单次传输上限（4095） / Length over limit
END_VAR
VAR
    nRemain          : INT                       ;  // 首帧之后的剩余字节 / Bytes after first frame
    nCf              : INT                       ;  // 连续帧数 / Consecutive frame count
END_VAR

IF (nTotalLen <= 7) OR (nFrameIndex < 1) OR (nStMinMs < 0) THEN
    nSeqNo := 0; nFrameCount := 0; nFcNeeded := 0; bSnWrap := FALSE; bLenExceed := FALSE;
    FC_DL_UdsFrameMultiFrameSeq := FALSE;
    RETURN;
END_IF;

bLenExceed := nTotalLen > 4095;

nRemain := nTotalLen - 6;
nCf := (nRemain + 6) / 7;                 // 向上取整：整数除法先加 (7−1)
nFrameCount := 1 + nCf;

nSeqNo := ((nFrameIndex - 1) MOD 15) + 1;
bSnWrap := (nSeqNo = 1) AND (nFrameIndex > 1);

IF nBlockSize > 0 THEN
    nFcNeeded := (nCf + nBlockSize - 1) / nBlockSize;
ELSE
    nFcNeeded := 0;
END_IF;

FC_DL_UdsFrameMultiFrameSeq := (bLenExceed = FALSE) AND (nSeqNo > 0);

END_FUNCTION
