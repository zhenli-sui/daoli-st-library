(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939SpnExtract
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 参数位域
 * 功能 (Function)       :
 *   按「起始位 + 位长 + 分辨率 + 偏移」从 8 字节数据场中取出一个 SPN 的物理量。
 *   J1939 把参数定义为任意位长的位域，跨字节是常态（如 SPN 190 从第 4 字节
 *   第 1 位起 16 位）。逐位取数看似慢，但 8 字节最多 8 次内层循环，比维护
 *   一张「按字节对齐」的特例表更不容易错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-71 附录 A
 *                         （参数位定义与分辨率/偏移约定）、SAE J1939-21 第 4.3 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；内部用 LREAL
 *                         累加仅为避免 32 位整数溢出，不做浮点控制
 * 接口约定 (Contract)   : 位序 LSB 优先：字节内 bit1 为最低位，首取位为字段 LSB
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aByte[1..8] : 数据场 8 字节，每字节 0..255（大端在总线，这里是手册位序）
//   nStartBit   : 起始位，1 基 [1..64]
//   nBitLen     : 位长 [1..31]；>31 请分段取（DINT 无法无损承载 32 位无符号）
//   rRes        : 分辨率，如 SPN190 为 0.125 rpm/bit
//   rOff        : 偏移，如扭矩类为 -125 %
// 计算口径 / formula:
//   raw = Σ bit_k * 2^k （k 自起始位起，起始位为 LSB）
//   value = raw * rRes + rOff
// 调用示例 / usage:
//   rRpm := FC_DL_J1939SpnExtract(aByte := aEec1, nStartBit := 25, nBitLen := 16,
//            rRes := 0.125, rOff := 0.0, rValue => rVal, bValid => bOk);
// 扫描周期 / 每收到一帧调用（8 字节一帧，逐参数调用或按需调用）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939SpnExtract : BOOL
VAR_INPUT
    aByte     : ARRAY[1..8] OF INT;   // 数据场 [0..255]
    nStartBit : INT;                  // 起始位 1 基
    nBitLen   : INT;                  // 位长
    rRes      : REAL;                 // 分辨率 [工程单位/bit]
    rOff      : REAL;                 // 偏移 [工程单位]
END_VAR
VAR_OUTPUT
    rValue : REAL;    // 物理量
    rRaw   : LREAL;   // 原始位值（调试用，精确整数）
    nEndBit: INT;     // 末位位置（1 基）
END_VAR
VAR
    aB : ARRAY[1..8] OF INT;
    i  : INT;
    k  : INT;
    j  : INT;
    nAbs : INT;
    nBi  : INT;
    nBp  : INT;
    nDiv : INT;
    nBit : INT;
    nPow : DINT;
END_VAR

// 段 1｜预置
rValue := 0.0;
rRaw := 0.0;
nEndBit := 0;
nPow := 1;
FOR i := 1 TO 8 DO
    aB[i] := aByte[i];
END_FOR;

// 段 2｜范围守卫
IF (nBitLen < 1) OR (nBitLen > 31) THEN
    FC_DL_J1939SpnExtract := FALSE;
    RETURN;
END_IF;
IF (nStartBit < 1) OR (nStartBit > 64) THEN
    FC_DL_J1939SpnExtract := FALSE;
    RETURN;
END_IF;
nEndBit := nStartBit + nBitLen - 1;
IF nEndBit > 64 THEN
    nEndBit := 0;
    FC_DL_J1939SpnExtract := FALSE;
    RETURN;
END_IF;
FOR i := 1 TO 8 DO
    IF (aB[i] < 0) OR (aB[i] > 255) THEN
        FC_DL_J1939SpnExtract := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜逐位取数（首取位为字段 LSB，按 2^k 加权，不能"累乘 2"——那会得到
// 位序镜像：0x1B2C 被读成 0x34D8，量级看着还像，数值全错）
nPow := 1;
FOR k := 0 TO nBitLen - 1 DO
    nAbs := nStartBit - 1 + k;
    nBi := nAbs / 8 + 1;
    nBp := nAbs MOD 8;
    nDiv := 1;
    FOR j := 1 TO nBp DO
        nDiv := nDiv * 2;
    END_FOR;
    nBit := (aB[nBi] / nDiv) MOD 2;
    IF nBit = 1 THEN
        rRaw := rRaw + DINT_TO_LREAL(nPow);
    END_IF;
    nPow := nPow * 2;
END_FOR;

// 段 4｜量化
rValue := LREAL_TO_REAL(rRaw) * rRes + rOff;
FC_DL_J1939SpnExtract := TRUE;
END_FUNCTION
