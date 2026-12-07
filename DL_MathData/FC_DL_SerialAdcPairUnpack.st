(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialAdcPairUnpack
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·采样值打包
 * 功能 (Function)       :
 *   两路 12 位 ADC 采样值的 3 字节紧凑打包解包（常见于电量模块与温控表）。
 *     打包：b0 = v0 低 8 位；b1 = v1 低 4 位 << 4 | v0 高 4 位；b2 = v1 高 8 位
 *     解包：v0 = b0 | (b1 AND 0x0F) << 8；v1 = b2 | (b1 AND 0xF0) << 4
 *   为什么用这个排布：3 字节传两路 12 位是无损的最紧凑方案（24 位刚好），多数国产
 *   多功能表沿用；但高低半字节混在一个字节里，字节序交换后会全乱，必须按位解释。
 *   输出同时给两个原始码值与换算后的量程百分比，方便直接判“是不是满量程”。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只解包，不判有效性；字节越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nB0           : INT                      ｜ 第 0 字节（0..255）
// [IN  ] nB1           : INT                      ｜ 第 1 字节（0..255，高低半字节混装）
// [IN  ] nB2           : INT                      ｜ 第 2 字节（0..255）
// [OUT ] nV0           : INT                      ｜ 通道 0 的 12 位码值（0..4095）
// [OUT ] nV1           : INT                      ｜ 通道 1 的 12 位码值（0..4095）
// [OUT ] fPct0         : REAL                     ｜ 通道 0 占满量程 %
// [OUT ] fPct1         : REAL                     ｜ 通道 1 占满量程 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: v0 = b0 + (b1 AND 0x0F)·256；v1 = b2 + (b1 AND 0xF0)·16
// 调用示例 / usage:
//   bOk := FC_DL_SerialAdcPairUnpack(nB0 := 16#34, nB1 := 16#A5, nB2 := 16#0C,
//            nV0 => n0, nV1 => n1, fPct0 => f0, fPct1 => f1, bOk => bV);
//   // v0 = 0x34 + 5×256 = 1332；v1 = 0x0C + 0xA0×16 = 2572
// 扫描周期 / scan:  每帧解析调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialAdcPairUnpack : BOOL
VAR_INPUT
    nB0            : INT;
    nB1            : INT;
    nB2            : INT;
END_VAR
VAR_OUTPUT
    nV0            : INT;
    nV1            : INT;
    fPct0          : REAL;
    fPct1          : REAL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; nV0 := 0; nV1 := 0; fPct0 := 0.0; fPct1 := 0.0;
IF (nB0 < 0) OR (nB0 > 255) OR (nB1 < 0) OR (nB1 > 255) OR (nB2 < 0) OR (nB2 > 255) THEN
    FC_DL_SerialAdcPairUnpack := FALSE;
    RETURN;
END_IF;

// 段 1｜按位解包
nV0 := nB0 + (nB1 MOD 16) * 256;
nV1 := nB2 + ((nB1 / 16) MOD 16) * 256;

// 段 2｜满量程百分比（4095 = 满量程）
fPct0 := INT_TO_REAL(nV0) / 4095.0 * 100.0;
fPct1 := INT_TO_REAL(nV1) / 4095.0 * 100.0;
bOk := TRUE;
FC_DL_SerialAdcPairUnpack := bOk;
END_FUNCTION
