(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CcpFrameCmdDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   CCP（ASAM MCD-1 v2.1）CRO 命令码解码：分类、DTO 期望长度、是否需 MTA：
 *      CCP 与 XCP 最大的差别是 DTO 首字节是"命令码回显 + 计数器"（0xFF 表示成功），
 *      且 UPLOAD 之前必须 SET_MTA。CCP 的 BUlLD_CHKSUM 与 PROGRAM 属刷写路径，
 *      与标定路径必须分开授权，否则一个误码就能把标定页当程序页擦掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : CRO 命令码 0~255、数据长度；输出类别、期望 DTO 字节数、依赖 MTA、刷写类
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCmdCode         : INT                        ｜ CRO 命令码
// [IN  ] nDataLen         : INT                        ｜ CRO 后续数据字节数
// [OUT ] iCmdClass        : INT                        ｜ 1连接 2内存 3上传 4刷写 5会话状态 6其他
// [OUT ] nDtoLen          : INT                        ｜ 期望 DTO 字节数（含回显）
// [OUT ] bNeedsMta        : BOOL                       ｜ 需先设 MTA
// [OUT ] bFlashPath       : BOOL                       ｜ 属刷写路径
// 计算口径 / formula: 0x02 SET_MTA/0x04 UPLOAD/0x03 DNLOAD/0x06 START_STOP/0x0B BUILD_CHKSUM
// 调用示例 / usage:
//   bOk := FC_DL_CcpFrameCmdDecode(nCmdCode := 16#04, nDataLen := 4, iCmdClass => iC,
//           nDtoLen => nL, bNeedsMta => bM, bFlashPath => bF);
//   // 期望输出: iCmdClass=3 nDtoLen=5 bNeedsMta=TRUE bFlashPath=FALSE
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CcpFrameCmdDecode : BOOL
VAR_INPUT
    nCmdCode         : INT                       ;  // CRO 命令码 / CRO command code
    nDataLen         : INT                       ;  // CRO 后续数据字节数 / Payload length
END_VAR
VAR_OUTPUT
    iCmdClass        : INT                       ;  // 1连接 2内存 3上传 4刷写 5会话状态 6其他 / Command class
    nDtoLen          : INT                       ;  // 期望 DTO 字节数（含回显） / Expected DTO length
    bNeedsMta        : BOOL                      ;  // 需先设 MTA / Requires MTA
    bFlashPath       : BOOL                      ;  // 属刷写路径 / Flash path
END_VAR

IF (nCmdCode < 0) OR (nCmdCode > 255) OR (nDataLen < 0) THEN
    iCmdClass := 0; nDtoLen := 0; bNeedsMta := FALSE; bFlashPath := FALSE;
    FC_DL_CcpFrameCmdDecode := FALSE;
    RETURN;
END_IF;

bNeedsMta := FALSE;
bFlashPath := FALSE;
nDtoLen := 1;                     // 默认只有命令回显

CASE nCmdCode OF
    16#01:
        iCmdClass := 1; nDtoLen := 8;                  // CONNECT：回显+状态+资源
    16#07:
        iCmdClass := 1; nDtoLen := 1;                  // DISCONNECT
    16#02:
        iCmdClass := 2; nDtoLen := 1;                  // SET_MTA
    16#03:
        iCmdClass := 2; bNeedsMta := TRUE; nDtoLen := 1;
    16#04:
        iCmdClass := 3; bNeedsMta := TRUE; nDtoLen := 1 + nDataLen;
    16#0C:
        iCmdClass := 3; bNeedsMta := TRUE; nDtoLen := 1 + 4;
    16#06:
        iCmdClass := 5; nDtoLen := 1;
    16#09, 16#0A, 16#0E, 16#0F:
        iCmdClass := 5; nDtoLen := 8;
    16#0B, 16#12, 16#13, 16#11:
        iCmdClass := 4; bFlashPath := TRUE; nDtoLen := 8;
ELSE
    iCmdClass := 6;
END_CASE;

FC_DL_CcpFrameCmdDecode := iCmdClass > 0;

END_FUNCTION
