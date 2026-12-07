(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IpHeaderChecksum
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·校验和
 * 功能 (Function)       :
 *   IPv4 首部 16 位反码和校验（RFC 1071），用于生成与校验两个方向。
 *     逐 16 位字求和（高字节在前），进位回卷到低 16 位，最后取反得校验和
 *     校验时把含校验和字段的整段求和，结果应为 0xFFFF
 *   为什么不能简单累加后截断：反码和必须把进位回卷（end-around carry），否则跨 64 KB
 *   的报文会有 1~2 个最低位的系统偏差；单次回卷足够，因为最多 60 字节首部。
 *   首部长度必须是 2 的倍数（20~60 字节），奇数长度判参数错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算校验和，不改报文；长度非法时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aHdr          : ARRAY[0..63] OF INT      ｜ 首部字节（0..255）
// [IN  ] nLenBytes     : INT                      ｜ 首部长度（20..60，偶数）
// [OUT ] nChecksum     : INT                      ｜ 计算出的校验和（0..65535）
// [OUT ] nAccum        : INT                      ｜ 回卷后的累加值（校验时用于判 0xFFFF）
// [OUT ] bVerifyOk     : BOOL                     ｜ 整段（含校验和字段）和为 0xFFFF
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: sum = Σ word_i（end-around carry）；checksum = ~sum；verify: sum = 0xFFFF
// 调用示例 / usage:
//   bOk := FC_DL_IpHeaderChecksum(aHdr := aIp, nLenBytes := 20, nChecksum => nC,
//            nAccum => nA, bVerifyOk => bV2, bOk => bV);
//   // 标准 20 字节首部算出 0xB861；若报文字段已含该校验和则 nAccum = 0xFFFF
// 扫描周期 / scan:  每构造/收到一个 IP 报文调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_IpHeaderChecksum : BOOL
VAR_INPUT
    aHdr           : ARRAY[0..63] OF INT;
    nLenBytes      : INT;
END_VAR
VAR_OUTPUT
    nChecksum      : INT;
    nAccum         : INT;
    bVerifyOk      : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nSum           : INT;
    nW             : INT;
END_VAR
bOk := FALSE; nChecksum := 0; nAccum := 0; bVerifyOk := FALSE;
IF (nLenBytes < 20) OR (nLenBytes > 60) THEN
    FC_DL_IpHeaderChecksum := FALSE;
    RETURN;
END_IF;
IF (nLenBytes MOD 2) <> 0 THEN
    FC_DL_IpHeaderChecksum := FALSE;
    RETURN;
END_IF;

// 段 1｜累加 16 位字（高字节在前）
nSum := 0;
FOR i := 0 TO (nLenBytes / 2) - 1 DO
    IF (aHdr[i * 2] < 0) OR (aHdr[i * 2] > 255) OR (aHdr[i * 2 + 1] < 0) OR (aHdr[i * 2 + 1] > 255) THEN
        FC_DL_IpHeaderChecksum := FALSE;
        RETURN;
    END_IF;
    nW := aHdr[i * 2] * 256 + aHdr[i * 2 + 1];
    nSum := nSum + nW;
    // 每加一次就回卷，保证不超 16 位（INT 在部分平台为 16 位有符号）
    IF nSum > 65535 THEN
        nSum := nSum - 65535;
    END_IF;
END_FOR;

nAccum := nSum;
nChecksum := 65535 - nSum;
IF nChecksum = 65536 THEN nChecksum := 0; END_IF;
bVerifyOk := nSum = 65535;
bOk := TRUE;
FC_DL_IpHeaderChecksum := bOk;
END_FUNCTION
