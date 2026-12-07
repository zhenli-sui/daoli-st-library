(*==============================================================================
 * 组件名称 (Component)  : FC_DL_XcpFrameCmdDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   XCP（ASAM MCD-1）命令码解码：分类、是否依赖 MTA 指针、最小报文长度：
 *      XCP 的 DOWNLOAD/UPLOAD/MODIFY_BITS 都是"先 SET_MTA 再访问"的两步语义，
 *      漏判 bNeedsMta 会向未设定的地址写数据——在标定场景下直接把参数写到 RAM 垃圾区。
 *      CONNECT/GET_SEED/UNLOCK 属会话与安全类，必须先于任何内存访问被处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 命令码 0~255；输出类别 1会话 2信息 3内存 4安全 5其它、依赖 MTA、最小长度
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCmdCode         : INT                        ｜ XCP 命令码 0~255
// [OUT ] iCmdClass        : INT                        ｜ 1会话 2信息 3内存 4安全 5其它
// [OUT ] bNeedsMta        : BOOL                       ｜ 需先设 MTA
// [OUT ] nMinLen          : INT                        ｜ 最小报文长度（字节）
// [OUT ] bKnown           : BOOL                       ｜ 已定义命令
// 计算口径 / formula: 0xFF CONNECT/0xFE DISCONNECT/0xF5 UPLOAD/0xF0 DOWNLOAD/0xF6 SET_MTA/0xED SHORT_DOWNLOAD
// 调用示例 / usage:
//   bOk := FC_DL_XcpFrameCmdDecode(nCmdCode := 16#F5, iCmdClass => iC,
//           bNeedsMta => bM, nMinLen => nL);
//   // 期望输出: iCmdClass=3 bNeedsMta=TRUE nMinLen=2
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_XcpFrameCmdDecode : BOOL
VAR_INPUT
    nCmdCode         : INT                       ;  // XCP 命令码 0~255 / Command code
END_VAR
VAR_OUTPUT
    iCmdClass        : INT                       ;  // 1会话 2信息 3内存 4安全 5其它 / Command class
    bNeedsMta        : BOOL                      ;  // 需先设 MTA / Requires MTA
    nMinLen          : INT                       ;  // 最小报文长度（字节） / Minimum packet length
    bKnown           : BOOL                      ;  // 已定义命令 / Known command
END_VAR

IF (nCmdCode < 0) OR (nCmdCode > 255) THEN
    iCmdClass := 0; bNeedsMta := FALSE; nMinLen := 0; bKnown := FALSE;
    FC_DL_XcpFrameCmdDecode := FALSE;
    RETURN;
END_IF;

bNeedsMta := FALSE;
nMinLen := 1;
iCmdClass := 0;

CASE nCmdCode OF
    16#FF, 16#FE, 16#FD, 16#FC, 16#FB, 16#FA:
        iCmdClass := 1;                                  // 连接/断开/状态/同步/ID
    16#F8, 16#F7:
        iCmdClass := 4;                                  // 取种子 / 解锁
    16#F6:
        iCmdClass := 3; bNeedsMta := FALSE; nMinLen := 8; // SET_MTA 自身设定指针
    16#F5, 16#F4, 16#F0, 16#ED, 16#D0:
        iCmdClass := 3; bNeedsMta := TRUE;  nMinLen := 2; // 上传/下载/改位
ELSE
    iCmdClass := 5;
END_CASE;

bKnown := iCmdClass > 0;
FC_DL_XcpFrameCmdDecode := bKnown;

END_FUNCTION
