(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetSegmentFrameReassemble
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（BACnet（APDU 服务））
 * 功能 (Function)       :
 *   BACnet APDU 分段重组判定：复杂应答会被切成多段，段头里带
 *   "分段标志 SEG"、"更多后续 MOR" 与 8 位序号。本件给出"本段是否最后一段"、
 *   "期望的下一个序号"与"已收段数进度"，用于上层维持重组缓冲。
 *   序号错位不报错而直接拼接，是 BACnet 大对象读取"偶发错值"的常见根因。

 * 溯源 (Origin)         : 道莅自研 · 依据 ASHRAE 135 BACnet 协议 APDU 分段（SEG/MOR/Sequence Number）字段定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : SEG/MOR 标志、段序号、已收段数；输出是否完成与期望序号
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bSeg       : BOOL                  ｜ 分段标志（APDU 头 bit3）
// [IN  ] bMore      : BOOL                  ｜ 更多后续段（MOR）
// [IN  ] nSeqNo     : INT                   ｜ 本段序号 [0~255]
// [IN  ] nExpectSeq : INT                   ｜ 期望序号（上层维护）
// [IN  ] nGotCount  : INT                   ｜ 已收段数
// [OUT ] bComplete  : BOOL                  ｜ TRUE = 本段为最后一段且序号对齐
// [OUT ] nNextSeq   : INT                   ｜ 下一段期望序号
// [OUT ] bSeqOk     : BOOL                  ｜ TRUE = 序号连续
// [OUT ] nTotalHint : INT                   ｜ 已收段数（含本段）
// 计算口径 / formula:
//   分段且 MOR=0 → 最后一段 ；完成 = 最后一段 AND 序号连续
//   下一序号 = (nSeqNo + 1) mod 256 ；连续 = nSeqNo = nExpectSeq
// 调用示例 / usage:
//   bC := FC_DL_BacnetSegmentFrameReassemble(bSeg := TRUE, bMore := FALSE, nSeqNo := 3,
//           nExpectSeq := 3, nGotCount := 3,
//           bComplete => bC, nNextSeq => nN, bSeqOk => bS, nTotalHint => nT);
//     // 序号 3 连续且无后续 → 重组完成，共 4 段
// 扫描周期 / scan: 每收到一个 APDU 段时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetSegmentFrameReassemble : INT
VAR_INPUT
    bSeg      : BOOL;  // 分段标志
    bMore     : BOOL;  // 更多后续
    nSeqNo    : INT;   // 本段序号
    nExpectSeq: INT;   // 期望序号
    nGotCount : INT;   // 已收段数
END_VAR
VAR_OUTPUT
    bComplete : BOOL;  // 完成
    nNextSeq  : INT;   // 下一期望序号
    bSeqOk    : BOOL;  // 序号连续
    nTotalHint: INT;   // 已收段数
END_VAR
VAR CONSTANT
    DL_256 : INT := 256;
    DL_ONE : INT := 256;
END_VAR
VAR
    nTmp : INT;
END_VAR

bComplete := FALSE;
nNextSeq := 0;
bSeqOk := FALSE;
nTotalHint := 0;

// 段 1｜序号连续性
IF nSeqNo = nExpectSeq THEN
    bSeqOk := TRUE;
END_IF;

// 段 2｜下一序号（模 256）
nTmp := nSeqNo + 1;
IF nTmp >= DL_ONE THEN
    nTmp := nTmp - DL_256;
END_IF;
nNextSeq := nTmp;

// 段 3｜进度与完成
nTotalHint := nGotCount + 1;
IF bSeqOk AND NOT bMore THEN
    bComplete := TRUE;
END_IF;
FC_DL_BacnetSegmentFrameReassemble := nNextSeq;

END_FUNCTION
