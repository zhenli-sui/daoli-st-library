(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpExceptionFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   解析 Modbus 异常响应：功能码最高位置 1（fc|0x80）+ 1 字节异常码，PDU 恒 2 字节。
 *   ① 识别异常必须用「功能码 >= 0x80」，不能用「功能码 > 0x2B」之类的区间判断，
 *      否则自定义功能码（0x41~0x7F）的正常响应会被误判成异常；
 *   ② 异常码决定处置方式，不能一律当通信故障重试：
 *      0x05 ACK（处理中，需等待）、0x06 SLAVE_BUSY（可退避重试）、
 *      0x0A GATEWAY_PATH（网关目标不可达，重试无意义）、0x0B GATEWAY_TARGET（目标无响应）；
 *   ③ 02 非法数据地址与 03 非法数据值属组态错误，重试 100 次也不会好，
 *      应报配置缺陷而不是通信质量差——把这两类混进"重试"是现场最常见的误诊。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 7 章（异常响应与异常码表）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nFuncRaw 为收到的首字节原值 0..255
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nFuncRaw  : INT ｜ 响应 PDU 首字节原值 0..255
// [IN ] nExcCode  : INT ｜ 响应 PDU 第 2 字节（异常码）0..255
// [IN ] nPduLen   : INT ｜ 实收 PDU 长度（异常响应必须恰为 2）
// [OUT] bIsExc    : BOOL ｜ 首字节 bit7 = 1
// [OUT] nFuncBase : INT  ｜ 剥掉异常位的原功能码
// [OUT] bKnownCode: BOOL ｜ 异常码在标准表内
// [OUT] nAction   : INT  ｜ 0=不可重试(组态/协议) 1=可退避重试 2=等待 3=换通道
// [OUT] bLenOk    : BOOL ｜ PDU 长度恰为 2
// [OUT] bBad      : BOOL ｜ 入参越界
// [RET] 可用      : BOOL（非 bBad）
// 计算口径 / formula: nFuncBase = nFuncRaw AND 0x7F（nFuncRaw >= 128 时）
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpExceptionFrameDecode(nFuncRaw := 131, nExcCode := 2,
//            nPduLen := 2, bIsExc => bE, nFuncBase => nFb, bKnownCode => bKc,
//            nAction => nAct, bLenOk => bL, bBad => bB);
// 扫描周期 / scan:  每收到异常帧调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpExceptionFrameDecode : BOOL
VAR_INPUT
    nFuncRaw : INT;   // 首字节原值 / Raw function byte
    nExcCode : INT;   // 异常码 / Exception code
    nPduLen  : INT;   // PDU 长度 / PDU length
END_VAR
VAR_OUTPUT
    bIsExc     : BOOL;   // 是异常响应 / Is exception
    nFuncBase  : INT;    // 原功能码 / Base function
    bKnownCode : BOOL;   // 标准异常码 / Known code
    nAction    : INT;    // 处置建议 / Suggested action
    bLenOk     : BOOL;   // 长度合规 / Length ok
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_EXC_BIT : INT := 128;   // 异常位 / Exception bit
END_VAR

FC_DL_ModbusTcpExceptionFrameDecode := FALSE;
bIsExc := FALSE; nFuncBase := 0; bKnownCode := FALSE; nAction := 0;
bLenOk := FALSE; bBad := FALSE;

// 段 1｜入参校验：首字节 0..255，异常码 0..255
IF (nFuncRaw < 0) OR (nFuncRaw > 255) OR (nExcCode < 0) OR (nExcCode > 255) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜异常位判定（只认 bit7，不认区间）
bIsExc := (nFuncRaw >= DL_EXC_BIT);
IF bIsExc THEN
    nFuncBase := nFuncRaw - DL_EXC_BIT;
ELSE
    nFuncBase := nFuncRaw;
END_IF;

// 段 3｜异常响应 PDU 恒 2 字节（功能码 + 异常码）
bLenOk := (nPduLen = 2);

// 段 4｜异常码 → 处置动作
CASE nExcCode OF
1:      // 非法功能
    bKnownCode := TRUE;
    nAction := 0;
2:      // 非法数据地址
    bKnownCode := TRUE;
    nAction := 0;
3:      // 非法数据值
    bKnownCode := TRUE;
    nAction := 0;
4:      // 从站设备故障
    bKnownCode := TRUE;
    nAction := 1;
5:      // 确认（处理中）
    bKnownCode := TRUE;
    nAction := 2;
6:      // 从站设备忙
    bKnownCode := TRUE;
    nAction := 1;
8:      // 存储奇偶校验错
    bKnownCode := TRUE;
    nAction := 1;
10:     // 网关路径不可用
    bKnownCode := TRUE;
    nAction := 3;
11:     // 网关目标设备无响应
    bKnownCode := TRUE;
    nAction := 3;
ELSE
    bKnownCode := FALSE;
    nAction := 0;
END_CASE;

FC_DL_ModbusTcpExceptionFrameDecode := TRUE;
END_FUNCTION
