(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpDataExchangeFrameSplit
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   DP 周期数据交换帧的切分：功能码字节里低 5 位是"本次数据字节数"，
 *   数据域前半是输入（从→主）、后半是输出（主→从），切分点由组态一致性
 *   决定的输入长度给出。切错一位就会把输出字节当输入读，表现为"写下不生效、
 *   读回是旧值"。

 * 溯源 (Origin)         : 道莅自研 · 依据 PI PROFIBUS DP 规范 数据交换帧（FC 字节数据长度位与输入/输出数据域划分）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : FC 字节、数据域总字节、组态输入字节数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byFc       : BYTE                  ｜ 功能码字节
// [IN  ] nDataBytes : INT                   ｜ 数据域实际总字节数
// [IN  ] nCfgInLen  : INT                   ｜ 组态输入字节数（从站 GSD 给）
// [OUT ] nFcLen     : INT                   ｜ FC 低 5 位声明的数据字节数
// [OUT ] bLenAgree  : BOOL                  ｜ TRUE = 声明与实际一致
// [OUT ] nInLen     : INT                   ｜ 实际切出的输入长度
// [OUT ] nOutLen    : INT                   ｜ 实际切出的输出长度
// [OUT ] bConsistent: BOOL                  ｜ TRUE = 与组态输入长度一致
// 计算口径 / formula:
//   nFcLen = byFc AND 0x1F ；声明长度应等于 nDataBytes
//   输入长度取 min(nCfgInLen, nDataBytes) ；输出 = 数据域 − 输入
//   一致性：nCfgInLen ≤ nDataBytes
// 调用示例 / usage:
//   bC := FC_DL_DpDataExchangeFrameSplit(byFc := 16#08, nDataBytes := 8, nCfgInLen := 4,
//           nFcLen => nF, bLenAgree => bA, nInLen => nI, nOutLen => nO, bConsistent => bC);
//     // 声明 8 = 实际 8；输入 4 输出 4
// 扫描周期 / scan: 每收/发一次数据交换帧
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpDataExchangeFrameSplit : INT
VAR_INPUT
    byFc      : BYTE;  // 功能码
    nDataBytes: INT;   // 数据域总字节
    nCfgInLen : INT;   // 组态输入字节
END_VAR
VAR_OUTPUT
    nFcLen      : INT; // 声明长度
    bLenAgree   : BOOL;// 长度自洽
    nInLen      : INT; // 输入长度
    nOutLen     : INT; // 输出长度
    bConsistent : BOOL;// 与组态一致
END_VAR
VAR CONSTANT
    DL_M1F : BYTE := 16#1F;
END_VAR

nFcLen := 0;
bLenAgree := FALSE;
nInLen := 0;
nOutLen := 0;
bConsistent := FALSE;

// 段 1｜声明长度
nFcLen := BYTE_TO_INT(byFc AND DL_M1F);
IF nFcLen = nDataBytes THEN
    bLenAgree := TRUE;
END_IF;

// 段 2｜输入/输出切分
IF nCfgInLen >= 0 AND nCfgInLen <= nDataBytes THEN
    nInLen := nCfgInLen;
    nOutLen := nDataBytes - nCfgInLen;
    bConsistent := TRUE;
ELSE
    nInLen := nDataBytes;
    nOutLen := 0;
END_IF;
FC_DL_DpDataExchangeFrameSplit := nInLen;

END_FUNCTION
