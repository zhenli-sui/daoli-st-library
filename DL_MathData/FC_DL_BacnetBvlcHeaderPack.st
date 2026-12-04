(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetBvlcHeaderPack
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet/IP 报文头
 * 功能 (Function)       :
 *   组 BACnet/IP 的 BVLC 头：类型 0x81、功能码、2 字节大端总长。
 *   BVLC 用的是网络字节序（大端），而 MS/TP 与多数现场总线是小端；
 *   同一网关里两边混写，长度字段会变成 0x0014 读成 0x1400 = 5120，
 *   接收端一直等 5 KB。本组件把序固定成大端并在注释里写死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 6.2 节
 *                         （BVLL 头格式、BVLC 功能码、长度含头部）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 输出 4 个字节（0..255），总长 = 4 + NPDU 长度
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nFunction : 0x00..0x15（0x0A 原始单播、0x0B 转发、0x04 转发 NPDU、0x05 注册）
//   nNpduLen  : NPDU 字节数 [1..65530]
// 计算口径 / formula: 总长 = 4 + nNpduLen，高位在前
// 调用示例 / usage:
//   bOk := FC_DL_BacnetBvlcHeaderPack(nFunction := 10, nNpduLen := 40,
//           nB0 => nB0, nB3 => nLenLo, nTotal => nTotal);
// 扫描周期 / 每发一帧调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetBvlcHeaderPack : BOOL
VAR_INPUT
    nFunction : INT;    // [0..21]
    nNpduLen  : INT;    // [1..65530]
END_VAR
VAR_OUTPUT
    nB0    : INT;   // 0x81
    nB1    : INT;   // 功能码
    nB2    : INT;   // 总长高字节
    nB3    : INT;   // 总长低字节
    nTotal : DINT;  // 总长
END_VAR

// 段 1｜预置
nB0 := 0;
nB1 := 0;
nB2 := 0;
nB3 := 0;
nTotal := 0;

// 段 2｜守卫
IF (nFunction < 0) OR (nFunction > 21) THEN
    FC_DL_BacnetBvlcHeaderPack := FALSE;
    RETURN;
END_IF;
IF (nNpduLen < 1) OR (nNpduLen > 65530) THEN
    FC_DL_BacnetBvlcHeaderPack := FALSE;
    RETURN;
END_IF;

// 段 3｜装配（大端）
nTotal := 4 + nNpduLen;
nB0 := 129;
nB1 := nFunction;
nB2 := DINT_TO_INT(nTotal / 256);
nB3 := DINT_TO_INT(nTotal MOD 256);
FC_DL_BacnetBvlcHeaderPack := TRUE;
END_FUNCTION
