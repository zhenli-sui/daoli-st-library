(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialBcdToIntSafe
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BCD 解码
 * 功能 (Function)       :
 *   两位/四位 BCD 转整数，逐 nibble 校验合法性（0..9）。
 *   为什么不能直接按十六进制读：BCD 的 0x1A 是非法码，直接读会得到 26；电表、温控器
 *   在通信受扰时经常发出这种码，静默按十六进制解释会把 26 当成真实值写进历史库。
 *   本件遇非法 nibble 时 bValid=FALSE，并把已解析的高位 nibble 输出，便于定位坏在哪一位。
 *   支持 nBytes=1（两位）或 2（四位），多字节时高位在前。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只解码并校验，不修正数据；字节数非 1/2 时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nByteHi       : INT                      ｜ 高位字节（0..255）
// [IN  ] nByteLo       : INT                      ｜ 低位字节（0..255，nBytes=1 时忽略）
// [IN  ] nBytes        : INT                      ｜ 字节数：1 或 2
// [OUT ] nValue        : INT                      ｜ 解码结果（非法时输出已解析部分）
// [OUT ] nBadNibble    : INT                      ｜ 首个非法 nibble 的序号（0=高字节高半，未发现为 −1）
// [OUT ] bValid        : BOOL                     ｜ 全部 nibble 合法
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: value = Σ nibble_i × 10^(位数−1−i)，每个 nibble 须 ≤9
// 调用示例 / usage:
//   bOk := FC_DL_SerialBcdToIntSafe(nByteHi := 16#20, nByteLo := 16#59, nBytes := 2,
//            nValue => nV, nBadNibble => nB, bValid => bV2, bOk => bV);
//   // 16#2059 → 2059，四个 nibble 全部合法；若低字节为 16#5A 则 nBadNibble=3
// 扫描周期 / scan:  每帧解析调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialBcdToIntSafe : BOOL
VAR_INPUT
    nByteHi        : INT;
    nByteLo        : INT;
    nBytes         : INT;
END_VAR
VAR_OUTPUT
    nValue         : INT;
    nBadNibble     : INT;
    bValid         : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    nW             : INT;
    i              : INT;
    nN             : INT;
    nAcc           : INT;
    nPos           : INT;
END_VAR
bOk := FALSE; nValue := 0; nBadNibble := -1; bValid := FALSE;
IF (nBytes < 1) OR (nBytes > 2) THEN
    FC_DL_SerialBcdToIntSafe := FALSE;
    RETURN;
END_IF;
IF (nByteHi < 0) OR (nByteHi > 255) OR (nByteLo < 0) OR (nByteLo > 255) THEN
    FC_DL_SerialBcdToIntSafe := FALSE;
    RETURN;
END_IF;

// 段 1｜拼成 16 位值（单字节只用低 8 位）
IF nBytes = 2 THEN
    nW := nByteHi * 256 + nByteLo;
ELSE
    nW := nByteHi;
END_IF;

// 段 2｜逐 nibble 从高到低累加，遇非法立即停并记录序号
nAcc := 0;
IF nBytes = 2 THEN
    nPos := 4096;
ELSE
    nPos := 16;
END_IF;
FOR i := 0 TO nBytes * 2 - 1 DO
    nN := (nW / nPos) MOD 16;
    IF nN > 9 THEN
        nBadNibble := i;
        EXIT;
    END_IF;
    nAcc := nAcc * 10 + nN;
    nPos := nPos / 16;
END_FOR;

nValue := nAcc;
bValid := nBadNibble < 0;
bOk := TRUE;
FC_DL_SerialBcdToIntSafe := bOk;
END_FUNCTION
