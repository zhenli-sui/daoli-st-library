(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdsFrameNegativeRespDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   UDS 否定响应码（NRC）动作映射与退避时长：
 *      0x78（requestCorrectlyReceived-ResponsePending）不是错误，是"还没算完，别超时"，
 *      必须延长等待而不是重发；0x21 可以退避重试，0x36 已超尝试次数必须等上电循环。
 *      把 0x78 当失败是刷写失败的头号原因：ECU 正在擦除 Flash，测试仪自己把连接断了。
 *      退避 = 50·2^n ms（上限 2000），n 为已重试次数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : NRC 0~255、已重试次数；输出动作类 1重试 2延时 3需解锁 4不可恢复 5继续等待
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nNrc             : INT                        ｜ 否定响应码 0~255
// [IN  ] nAttempt         : INT                        ｜ 已重试次数
// [OUT ] iActionClass     : INT                        ｜ 动作类 1重试 2延时 3解锁 4致命 5等待
// [OUT ] nBackoffMs       : INT                        ｜ 建议退避 ms
// [OUT ] bPending         : BOOL                       ｜ 处于 PENDING（0x78）
// [OUT ] bFatal           : BOOL                       ｜ 不可恢复
// [LOC ] nAtt             : INT                        ｜ 钳位重试次数
// [LOC ] i                : INT                        ｜ 退避指数循环变量
// 计算口径 / formula: 0x78→继续等待；0x21/0x22→退避重试；0x33→需安全访问；0x36/0x10→不可恢复
// 调用示例 / usage:
//   bOk := FC_DL_UdsFrameNegativeRespDecode(nNrc := 16#21, nAttempt := 2,
//           iActionClass => iA, nBackoffMs => nM, bPending => bP);
//   // 期望输出: iActionClass=1 nBackoffMs=200 bPending=FALSE
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UdsFrameNegativeRespDecode : BOOL
VAR_INPUT
    nNrc             : INT                       ;  // 否定响应码 0~255 / Negative response code
    nAttempt         : INT                       ;  // 已重试次数 / Retry attempt
END_VAR
VAR_OUTPUT
    iActionClass     : INT                       ;  // 动作类 1重试 2延时 3解锁 4致命 5等待 / Action class
    nBackoffMs       : INT                       ;  // 建议退避 ms / Backoff time
    bPending         : BOOL                      ;  // 处于 PENDING（0x78） / Response pending
    bFatal           : BOOL                      ;  // 不可恢复 / Fatal
END_VAR
VAR
    nAtt             : INT                       ;  // 钳位重试次数 / Clamped attempts
    i                : INT                       ;  // 退避指数循环变量 / Exponent loop index
END_VAR

IF (nNrc < 0) OR (nNrc > 255) THEN
    iActionClass := 4; nBackoffMs := 0; bPending := FALSE; bFatal := TRUE;
    FC_DL_UdsFrameNegativeRespDecode := FALSE;
    RETURN;
END_IF;

nAtt := nAttempt;
IF nAtt < 0 THEN nAtt := 0; END_IF;
IF nAtt > 5 THEN nAtt := 5; END_IF;

bPending := FALSE;
bFatal := FALSE;
nBackoffMs := 0;

CASE nNrc OF
    16#78:
        iActionClass := 5; bPending := TRUE; nBackoffMs := 0;
    16#21:
        iActionClass := 1;
        nBackoffMs := 50;
        FOR i := 1 TO nAtt DO
            nBackoffMs := nBackoffMs * 2;
        END_FOR;
        IF nBackoffMs > 2000 THEN nBackoffMs := 2000; END_IF;
    16#22:
        iActionClass := 2; nBackoffMs := 500;
    16#37:
        iActionClass := 2; nBackoffMs := 10000;
    16#33, 16#35:
        iActionClass := 3; nBackoffMs := 0;
    16#36:
        iActionClass := 4; bFatal := TRUE;
    16#10, 16#11, 16#12, 16#13, 16#24, 16#31:
        iActionClass := 4; bFatal := TRUE;
ELSE
    iActionClass := 1; nBackoffMs := 100;
END_CASE;

FC_DL_UdsFrameNegativeRespDecode := bFatal = FALSE;

END_FUNCTION
