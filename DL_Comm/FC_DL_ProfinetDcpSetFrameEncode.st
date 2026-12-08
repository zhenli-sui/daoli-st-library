(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfinetDcpSetFrameEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·PROFINET·DCP 帧
 * 功能 (Function)       :
 *   PROFINET DCP Set 请求帧长度与合法性校验。
 *     帧长 = BlockHeader(2) + BlockLen(2) + Option(1) + SubOption(1) + Seq(2) + Data
 *   为什么必须先算帧长：DCP 是二层裸帧，以太网最小 60 字节，
 *   帧长不足会被网卡填充，BlockLen 与实际不符，设备端直接丢帧且不回报错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : Option/SubOption 用规范枚举值；Data 长度由调用方给
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iOption        : INT                      ｜ Option 码（1..255）
// [IN  ] iSuboption     : INT                      ｜ SubOption 码（1..255）
// [IN  ] iDataLen       : INT                      ｜ 数据字节（0..1400）
// [OUT ] iFrameLen      : INT                      ｜ 整帧字节
// [OUT ] bValid         : BOOL                     ｜ 参数合法
// [LOC ] iHdr           : INT                      ｜ 固定头长度
// 计算口径 / formula:
//   len = 8 + data_len；valid = (option>0) AND (suboption>0)
// 调用示例 / usage:
//   r := FC_DL_ProfinetDcpSetFrameEncode(iOption := 1, iSuboption := 2, iDataLen := 16,
//                iFrameLen => 24, bValid => TRUE);
//   // Option 1 / Sub 2 / 数据 16 字节 → 整帧 24 字节 → iFrameLen=24；bValid=TRUE
// 扫描周期 / scan:  事件触发（每次发 DCP 请求前）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ProfinetDcpSetFrameEncode : BOOL
VAR_INPUT
    iOption        : INT                       ;  // Option 码（1..255） / option
    iSuboption     : INT                       ;  // SubOption 码（1..255） / suboption
    iDataLen       : INT                       ;  // 数据字节（0..1400） / data length
END_VAR
VAR_OUTPUT
    iFrameLen      : INT                       ;  // 整帧字节 / frame length
    bValid         : BOOL                      ;  // 参数合法 / valid
END_VAR
VAR
    iHdr           : INT                       ;  // 固定头长度 / fixed header
END_VAR
VAR CONSTANT
    DCP_HDR                   : INT      := 8                ;  // 固定头字节 / fixed header bytes
    MIN_ETH                   : INT      := 60               ;  // 以太网最小帧 / min ethernet frame
END_VAR
bValid := (iOption > 0) AND (iSuboption > 0) AND (iDataLen >= 0);
iFrameLen := 0;

IF bValid THEN
    iHdr := 8;
    iFrameLen := iHdr + iDataLen;
END_IF;

FC_DL_ProfinetDcpSetFrameEncode := bValid;
END_FUNCTION
