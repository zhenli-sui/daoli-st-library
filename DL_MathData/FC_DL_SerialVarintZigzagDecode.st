(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialVarintZigzagDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·变长整数
 * 功能 (Function)       :
 *   Varint（7 位一组、最高位续位）与 ZigZag（有符号折叠）联合解码。
 *     累加：v = Σ (b_i AND 0x7F) × 128^i，直到某字节最高位为 0
 *     折叠还原：v 偶 → v/2；v 奇 → −(v+1)/2
 *   为什么 ZigZag 要用奇偶判断而不是移位异或：IEC 的 SHR 对负数实现不一（有的算术右移
 *   补符号位，有的逻辑右移补 0），用奇偶分支在两种实现下结果一致。
 *   最多 10 字节（64 位）；超过 10 字节仍未见到终止位，判格式错而不是继续读。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只解码，不改缓冲；起始位置或长度越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf          : ARRAY[0..15] OF INT      ｜ 字节缓冲（0..255）
// [IN  ] nStart        : INT                      ｜ 起始下标（0..15）
// [IN  ] nBufLen       : INT                      ｜ 缓冲有效长度（1..16）
// [OUT ] nValue        : DINT                     ｜ 解码后的有符号整数
// [OUT ] nBytesUsed    : INT                      ｜ 实际消耗字节数
// [OUT ] bOk           : BOOL                     ｜ 格式合法
// 计算口径 / formula: v = Σ(b_i AND 7F)·128^i；偶→v/2，奇→−(v+1)/2
// 调用示例 / usage:
//   bOk := FC_DL_SerialVarintZigzagDecode(aBuf := aRx, nStart := 2, nBufLen := 8,
//            nValue => nV, nBytesUsed => nN, bOk => bV);
//   // 字节 AC 01 → v = 0x2C + 1×128 = 172（偶）→ 86；占 2 字节
// 扫描周期 / scan:  每收到一帧解码一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialVarintZigzagDecode : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..15] OF INT;
    nStart         : INT;
    nBufLen        : INT;
END_VAR
VAR_OUTPUT
    nValue         : DINT;
    nBytesUsed     : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    k              : INT;
    nB             : INT;
    b              : DINT;
    fMul           : DINT;
    bDone          : BOOL;
END_VAR
bOk := FALSE; nValue := 0; nBytesUsed := 0;
IF (nStart < 0) OR (nStart > 15) OR (nBufLen < 1) OR (nBufLen > 16) OR (nStart >= nBufLen) THEN
    FC_DL_SerialVarintZigzagDecode := FALSE;
    RETURN;
END_IF;

// 段 1｜按 7 位组累加，最多 10 字节
b := 0;
fMul := 1;
bDone := FALSE;
k := 0;
FOR i := nStart TO nBufLen - 1 DO
    nB := aBuf[i];
    IF (nB < 0) OR (nB > 255) THEN
        FC_DL_SerialVarintZigzagDecode := FALSE;
        RETURN;
    END_IF;
    b := b + (nB MOD 128) * fMul;
    k := k + 1;
    IF (nB / 128) = 0 THEN
        bDone := TRUE;
        EXIT;
    END_IF;
    IF k >= 10 THEN
        EXIT;
    END_IF;
    fMul := fMul * 128;
END_FOR;

IF NOT bDone THEN
    // 未见到终止位：格式错，不猜
    FC_DL_SerialVarintZigzagDecode := FALSE;
    RETURN;
END_IF;
nBytesUsed := k;

// 段 2｜ZigZag 还原（奇偶分支，规避 SHR 语义差异）
IF (b MOD 2) = 0 THEN
    nValue := b / 2;
ELSE
    nValue := 0 - ((b + 1) / 2);
END_IF;

bOk := TRUE;
FC_DL_SerialVarintZigzagDecode := bOk;
END_FUNCTION
