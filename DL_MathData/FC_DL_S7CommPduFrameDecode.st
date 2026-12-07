(*==============================================================================
 * 组件名称 (Component)  : FC_DL_S7CommPduFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   S7comm PDU 头解码与长度自洽校验：协议标识 0x32、ROSCTR（1 作业/2 应答/3 用户数据/7 确认）、
 *   冗余标识、PDU 参考、参数长、数据长；与 TPKT 总长比对，判截断与粘包。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · S7 通信 PDU 头（10 字节）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : TPKT 总长 = 4(TPKT)+3(COTP)+10(S7 头)+参数长+数据长；不等判异常
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byProto          : BYTE                       ｜ 协议标识（应为 0x32）
// [IN  ] byRosctr         : BYTE                       ｜ ROSCTR
// [IN  ] iParamLen        : INT                        ｜ 参数长度
// [IN  ] iDataLen         : INT                        ｜ 数据长度
// [IN  ] iTotalLen        : INT                        ｜ TPKT 总长
// [OUT ] bProtoOk         : BOOL                       ｜ 协议标识与 ROSCTR 合法
// [OUT ] bLenOk           : BOOL                       ｜ 长度自洽
// [OUT ] iDiff            : INT                        ｜ 实际-需要 差值
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] iNeed            : INT                        ｜ 应有总长
// 计算口径 / formula: need = 17 + paramLen + dataLen；diff = total - need
// 调用示例 / usage:
//   (* 参数 14 数据 0，TPKT 31 -> need=31，diff=0 自洽 *)
//   FC_DL_S7CommPduFrameDecode(16#32, 1, 14, 0, 31, bProtoOk, bLenOk, iDiff);
// 扫描周期 / scan:  每个 TPKT 报文一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_S7CommPduFrameDecode : BOOL
VAR_INPUT
    byProto          : BYTE                      ;  // 协议标识（应为 0x32） / protocol id
    byRosctr         : BYTE                      ;  // ROSCTR / ROSCTR
    iParamLen        : INT                       ;  // 参数长度 / param length
    iDataLen         : INT                       ;  // 数据长度 / data length
    iTotalLen        : INT                       ;  // TPKT 总长 / TPKT length
END_VAR
VAR_OUTPUT
    bProtoOk         : BOOL                      ;  // 协议标识与 ROSCTR 合法 / protocol ok
    bLenOk           : BOOL                      ;  // 长度自洽 / length ok
    iDiff            : INT                       ;  // 实际-需要 差值 / difference
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    iNeed            : INT                       ;  // 应有总长 / needed length
END_VAR

bProtoOk := (byProto = 16#32) AND (byRosctr >= 1) AND (byRosctr <= 7)
            AND (byRosctr <> 4) AND (byRosctr <> 5) AND (byRosctr <> 6);
bLenOk := FALSE;
iDiff := 0;
IF (iParamLen >= 0) AND (iDataLen >= 0) THEN
    iNeed := 17 + iParamLen + iDataLen;
    iDiff := iTotalLen - iNeed;
    bLenOk := bProtoOk AND (iDiff = 0);
END_IF;

END_FUNCTION
