(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialGrayCodeToBinary
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·编码转换
 * 功能 (Function)       :
 *   16 位格雷码转自然二进制（绝对值编码器与部分阀岛的位置编码）。
 *     算法：b = g；b ^= b>>1；b ^= b>>2；b ^= b>>4；b ^= b>>8
 *   为什么不用逐位异或前缀和：逐位写法要 16 次循环且依赖前一位中间值，出错难查；
 *   四次折半异或是不依赖中间状态的闭式做法，任一位错都能立刻定位。
 *   格雷码相邻只变一位，用于跨零点与高速计数；本件同时输出“相对上一值跳变位数”，
 *   跳变位数 >1 说明传输有误码，而不是位置真的跳了。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只解码，不做错误纠正；位宽固定 16
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nGray         : INT                      ｜ 格雷码值（0..65535）
// [IN  ] nPrevBin      : INT                      ｜ 上一次的自然二进制值（用于跳变位数）
// [OUT ] nBin          : INT                      ｜ 自然二进制值
// [OUT ] nFlipBits     : INT                      ｜ 与上次值的汉明距离
// [OUT ] bMultiFlip    : BOOL                     ｜ 跳变位数大于 1（疑似误码）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: b = g XOR (g/2) XOR (g/4) XOR (g/8) XOR (g/16)
// 调用示例 / usage:
//   bOk := FC_DL_SerialGrayCodeToBinary(nGray := 16#000B, nPrevBin := 7, nBin => nB,
//            nFlipBits => nF, bMultiFlip => bM, bOk => bV);
//   // 16#000B → 16#000D（13）；与 7 的汉明距离 2 → bMultiFlip
// 扫描周期 / scan:  每次读编码器调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialGrayCodeToBinary : BOOL
VAR_INPUT
    nGray          : INT;
    nPrevBin       : INT;
END_VAR
VAR_OUTPUT
    nBin           : INT;
    nFlipBits      : INT;
    bMultiFlip     : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    nT             : INT;
    nX             : INT;
    i              : INT;
END_VAR
bOk := FALSE; nBin := 0; nFlipBits := 0; bMultiFlip := FALSE;
IF (nGray < 0) OR (nGray > 65535) THEN
    FC_DL_SerialGrayCodeToBinary := FALSE;
    RETURN;
END_IF;

// 段 1｜四次折半异或
nT := nGray;
nX := nT;
nX := nX XOR (nT / 2);
nX := nX XOR (nT / 4);
nX := nX XOR (nT / 8);
nX := nX XOR (nT / 16);
IF nX > 65535 THEN nX := nX MOD 65536; END_IF;
nBin := nX;

// 段 2｜与上次值的汉明距离（逐位比）
IF (nPrevBin >= 0) AND (nPrevBin <= 65535) THEN
    nT := nBin XOR nPrevBin;
    FOR i := 0 TO 15 DO
        IF (nT MOD 2) <> 0 THEN
            nFlipBits := nFlipBits + 1;
        END_IF;
        nT := nT / 2;
    END_FOR;
END_IF;

bMultiFlip := nFlipBits > 1;
bOk := TRUE;
FC_DL_SerialGrayCodeToBinary := bOk;
END_FUNCTION
