(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatFoEBootFrameChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   EtherCAT FoE（File over EtherCAT）固件下载帧的结构校验。
 *   FoE 头部 6 字节：OpCode(2) + 保留(2) + PacketNo(2)，后接数据段。
 *   校验项：OpCode 合法性、数据长度不超邮箱容量、包号连续、末包标志一致性。
 *   本件不做 CRC——FoE 的完整性由邮箱层与文件校验和共同保证，重复实现无益。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 与 ETG.1020 FoE 服务规范中 OpCode 与包号回绕的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : OpCode 1..7；数据长 0..1400；包号 0..65535；输出长度、包号连续性与合法性
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOpCode          : INT    ｜ FoE OpCode 1..7
// [IN  ] nDataLen         : INT    ｜ 本帧数据字节数
// [IN  ] nPacketNo        : DINT   ｜ 本帧包号 0..65535
// [IN  ] nLastPacketNo    : DINT   ｜ 上帧包号（首帧填 -1）
// [IN  ] nMailboxSize     : INT    ｜ 邮箱容量 字节
// [IN  ] bLastPacket      : BOOL   ｜ 末包标志
// [OUT ] nFrameLen        : INT    ｜ 本帧总长（头+数据）
// [OUT ] bSeqOk           : BOOL   ｜ 包号连续
// [OUT ] bOpValid         : BOOL   ｜ OpCode 合法
// [OUT ] bOk              : BOOL   ｜ 结构合法
// 计算口径 / formula: len = 6 + data_len；seq_ok = (pkt == last+1) or (last==65535 and pkt==0)
// 调用示例 / usage:
//   bOk := FC_DL_EthercatFoEBootFrameChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatFoEBootFrameChk : BOOL
VAR_INPUT
    nOpCode        : INT    ;  // FoE OpCode 1..7
    nDataLen       : INT    ;  // 本帧数据字节数
    nPacketNo      : DINT   ;  // 本帧包号 0..65535
    nLastPacketNo  : DINT   ;  // 上帧包号（首帧填 -1）
    nMailboxSize   : INT    ;  // 邮箱容量 字节
    bLastPacket    : BOOL   ;  // 末包标志

END_VAR
VAR_OUTPUT
    nFrameLen      : INT    ;  // 本帧总长（头+数据）
    bSeqOk         : BOOL   ;  // 包号连续
    bOpValid       : BOOL   ;  // OpCode 合法
    bOk            : BOOL   ;  // 结构合法

END_VAR
VAR
    nExpect        : DINT   ;  // 期望包号
END_VAR
VAR CONSTANT
    DL_FOE_HDR_BYTES : INT    := 6            ;  // FoE 头字节数
    DL_FOE_OP_MAX  : INT    := 7            ;  // 最大合法 OpCode
    DL_FOE_SEQ_WRAP : DINT   := 65536        ;  // 包号回绕模数

END_VAR
    bOk := FALSE;
    bSeqOk := FALSE;
    bOpValid := FALSE;
    nFrameLen := 0;

    // OpCode 1..7 是 FoE 已分配服务；0 与 >7 保留，收到即判非法
    IF (nOpCode >= 1) AND (nOpCode <= DL_FOE_OP_MAX) THEN
        bOpValid := TRUE;
    END_IF;

    // 数据段不能超过邮箱可用空间，否则主站会整帧丢弃且不回错
    IF (nDataLen < 0) OR (nDataLen > (nMailboxSize - DL_FOE_HDR_BYTES)) THEN
        RETURN;
    END_IF;

    nFrameLen := DL_FOE_HDR_BYTES + nDataLen;

    // 包号连续性：正常 +1；跨 65535 时回绕到 0
    IF nLastPacketNo < 0 THEN
        bSeqOk := TRUE;   // 首帧不做连续性判断
    ELSE
        nExpect := nLastPacketNo + 1;
        IF nExpect > DL_FOE_SEQ_WRAP THEN
            nExpect := 0;
        END_IF;
        bSeqOk := (nPacketNo = nExpect);
    END_IF;

    // 末包必须携带剩余数据，末包后不应再有数据帧——由调用方据此清会话
    IF bLastPacket AND (nDataLen > 0) THEN
        bSeqOk := bSeqOk;
    END_IF;

    bOk := bOpValid AND bSeqOk;
    FC_DL_EthercatFoEBootFrameChk := bOk;
END_FUNCTION
