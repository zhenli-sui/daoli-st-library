(*==============================================================================
 * 组件名称 (Component)  : FC_DL_XcpFrameCtoDtoAddrMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   XCP 报文标识（PID）到通道类型的映射：
 *      0xC0~0xC3 = 命令（CRO/CMD），0xD0~0xD7 = 同步数据（DTO/DAQ），
 *      0xFE = ERR，0xFF = RES，0xFC = EV，0xFD = SERV，0xFB = DAQ，0xFA = STIM。
 *      按 PID 分派是"一句话写错就整条链断"的地方：把 0xD3 当命令处理，
 *      会把 DAQ 的采样数据当命令码解析，表现为"标定值乱跳"而不是报错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : PID 0~255；输出类型码与通道号（0~7，非通道类为 0）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPid             : INT                        ｜ 报文 PID 0~255
// [OUT ] iKind            : INT                        ｜ 0无效 1命令 2DAQ 3错误 4响应 5事件 6服务
// [OUT ] nChannel         : INT                        ｜ 通道号 0~7
// [OUT ] bIsCommand       : BOOL                       ｜ 是命令报文
// [OUT ] bIsData          : BOOL                       ｜ 是数据报文
// 计算口径 / formula: 0xC0-0xC3 命令; 0xD0-0xD7 DAQ; 0xFE ERR; 0xFF RES; 0xFC EV; 0xFD SERV
// 调用示例 / usage:
//   bOk := FC_DL_XcpFrameCtoDtoAddrMap(nPid := 16#D3, iKind => iK, nChannel => nC,
//           bIsData => bD);
//   // 期望输出: iKind=2 nChannel=3 bIsData=TRUE
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_XcpFrameCtoDtoAddrMap : BOOL
VAR_INPUT
    nPid             : INT                       ;  // 报文 PID 0~255 / Packet id
END_VAR
VAR_OUTPUT
    iKind            : INT                       ;  // 0无效 1命令 2DAQ 3错误 4响应 5事件 6服务 / Packet kind
    nChannel         : INT                       ;  // 通道号 0~7 / Channel index
    bIsCommand       : BOOL                      ;  // 是命令报文 / Command packet
    bIsData          : BOOL                      ;  // 是数据报文 / Data packet
END_VAR

IF (nPid < 0) OR (nPid > 255) THEN
    iKind := 0; nChannel := 0; bIsCommand := FALSE; bIsData := FALSE;
    FC_DL_XcpFrameCtoDtoAddrMap := FALSE;
    RETURN;
END_IF;

bIsCommand := FALSE;
bIsData := FALSE;
nChannel := 0;

IF (nPid >= 16#C0) AND (nPid <= 16#C3) THEN
    iKind := 1; bIsCommand := TRUE; nChannel := nPid - 16#C0;
ELSIF (nPid >= 16#D0) AND (nPid <= 16#D7) THEN
    iKind := 2; bIsData := TRUE;  nChannel := nPid - 16#D0;
ELSIF nPid = 16#FE THEN
    iKind := 3;
ELSIF nPid = 16#FF THEN
    iKind := 4;
ELSIF nPid = 16#FC THEN
    iKind := 5;
ELSIF (nPid = 16#FD) OR (nPid = 16#FB) OR (nPid = 16#FA) THEN
    iKind := 6;
ELSE
    iKind := 0;
END_IF;

FC_DL_XcpFrameCtoDtoAddrMap := iKind > 0;

END_FUNCTION
