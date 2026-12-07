(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdsFrameSidClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   UDS 服务标识（SID）分区与抑制正响应位解析：
 *      ISO 14229 的 SID 高 1 位是"抑制正响应"（suppressPosRspMsgIndicationBit），
 *      真正的服务号 = SID MOD 128。直接拿原始 SID 去查表，会把 0xA2 当成未知服务，
 *      而它其实就是"0x22 读数据 + 不要回正响应"——这是诊断脚本里最常见的分派错误。
 *      本件按功能把服务分成 10 类，供上层状态机按类而非按具体服务号分支。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : SID 原始字节 0~255；输出服务基号、类别 1~10、抑制位
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nSidRaw          : INT                        ｜ 原始 SID 0~255
// [OUT ] nSidBase         : INT                        ｜ 服务基号 0~127
// [OUT ] iServiceClass    : INT                        ｜ 类别 1会话 2读 3写 4例程 5安全 6DTC 7保活 8复位 9传输 10否定
// [OUT ] bSuppressRsp     : BOOL                       ｜ 抑制正响应位
// [OUT ] bKnown           : BOOL                       ｜ 已定义服务
// 计算口径 / formula: base=SID MOD 128；suppress=SID>=128；0x22→2 读，0x2E→3 写，0x31→4 例程
// 调用示例 / usage:
//   bOk := FC_DL_UdsFrameSidClassify(nSidRaw := 16#A2, nSidBase => nB,
//           iServiceClass => iC, bSuppressRsp => bS);
//   // 期望输出: nSidBase=34(0x22) iServiceClass=2 bSuppressRsp=TRUE
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UdsFrameSidClassify : BOOL
VAR_INPUT
    nSidRaw          : INT                       ;  // 原始 SID 0~255 / Raw service identifier
END_VAR
VAR_OUTPUT
    nSidBase         : INT                       ;  // 服务基号 0~127 / Base service id
    iServiceClass    : INT                       ;  // 类别 1会话 2读 3写 4例程 5安全 6DTC 7保活 8复位 9传输 10否定 / Service class
    bSuppressRsp     : BOOL                      ;  // 抑制正响应位 / Suppress positive response
    bKnown           : BOOL                      ;  // 已定义服务 / Defined service
END_VAR

IF (nSidRaw < 0) OR (nSidRaw > 255) THEN
    nSidBase := 0; iServiceClass := 0; bSuppressRsp := FALSE; bKnown := FALSE;
    FC_DL_UdsFrameSidClassify := FALSE;
    RETURN;
END_IF;

bSuppressRsp := nSidRaw >= 128;
nSidBase := nSidRaw MOD 128;

CASE nSidBase OF
    16#10, 16#11:                          iServiceClass := 1;   // 会话控制 / ECU 复位
    16#14:                                 iServiceClass := 6;   // 清除 DTC
    16#19:                                 iServiceClass := 6;   // 读 DTC
    16#22, 16#23, 16#24:                   iServiceClass := 2;   // 读数据
    16#27:                                 iServiceClass := 5;   // 安全访问
    16#28, 16#3E, 16#85:                   iServiceClass := 7;   // 通信/DTC 设置/保活
    16#2E, 16#2F:                          iServiceClass := 3;   // 写数据 / IO 控制
    16#31:                                 iServiceClass := 4;   // 例程控制
    16#34, 16#35, 16#36, 16#37:            iServiceClass := 9;   // 下载/传输
    16#7F:                                 iServiceClass := 10;  // 否定响应
ELSE
    iServiceClass := 0;
END_CASE;

bKnown := iServiceClass > 0;
FC_DL_UdsFrameSidClassify := bKnown;

END_FUNCTION
