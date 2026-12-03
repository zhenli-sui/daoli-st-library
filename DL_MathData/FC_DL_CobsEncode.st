(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CobsEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : COBS（Consistent Overhead Byte Stuffing）编码。用一种「前置
 *                         计数码」把载荷里的 0x00 全部消掉，于是 0x00 可以当唯一定界符，
 *                         且最坏开销只有 1/254（比 DLE 转义最坏 2× 小得多）。CAN/串口
 *                         分包、以及带 CRC 的二进制协议成帧都用它。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Cheshire & Baker, "Consistent
 *                         Overhead Byte Stuffing", IEEE/ACM Trans. Networking 7(2) 1999
 *                         第 2 节编码算法描述独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅 BYTE 数组与 INT 运算。
 * 接口约定 (Contract)   : 输出容量必须 ≥ nLen + nLen/254 + 1；不足时置 bOverflow 并返回 0。
 *                         编码结果不含定界符，调用方在其后自行追加 16#00。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn  : ARRAY[0..255] OF BYTE ｜ 原始载荷
// [IN   ] nLen : INT ｜ 载荷长度，0..256
// [IN_OUT] aOut : ARRAY[0..259] OF BYTE ｜ 编码输出
// [OUT  ] bOverflow : BOOL ｜ 输出容量不足
// [RET  ] 编码长度 : INT ｜ 不含尾部定界符
// 计算口径 / formula: 每段最多 254 个非零字节，前置一字节码 = 段长+1；遇 0x00 结束当前段
// 调用示例 / usage: nN := FC_DL_CobsEncode(aIn := aPayload, nLen := 8, aOut := aCod,
//   bOverflow => bO); aTxBuf[nN] := 16#00;   // 自行补定界符
// 扫描周期 / scan:  FUNCTION 无状态；每次成帧调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CobsEncode : INT
VAR_INPUT
    aIn  : ARRAY[0..255] OF BYTE;
    nLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..259] OF BYTE;
END_VAR
VAR_OUTPUT
    bOverflow : BOOL;
END_VAR
VAR
    i        : INT;
    nOut     : INT;
    nCodeIdx : INT;
    nCode    : INT;
    nCap     : INT;
    bStop    : BOOL;
END_VAR

bOverflow := FALSE;
FC_DL_CobsEncode := 0;
nCap := 260;

IF (nLen < 0) OR (nLen > 256) THEN
    bOverflow := TRUE;
    RETURN;
END_IF;

nOut := 1;                                     (* 预留首段码位 *)
nCodeIdx := 0;
nCode := 1;
aOut[0] := 1;
bStop := FALSE;

FOR i := 0 TO nLen - 1 DO
    IF bStop THEN
        EXIT;
    END_IF;
    IF aIn[i] <> 16#00 THEN
        IF nOut >= nCap THEN
            bOverflow := TRUE;
            bStop := TRUE;
        ELSE
            aOut[nOut] := aIn[i];
            nOut := nOut + 1;
            nCode := nCode + 1;
            (* 段满 254：封码并开新段 *)
            IF nCode = 255 THEN
                aOut[nCodeIdx] := 255;
                nCodeIdx := nOut;
                IF nOut >= nCap THEN
                    bOverflow := TRUE;
                    bStop := TRUE;
                ELSE
                    aOut[nOut] := 1;
                    nOut := nOut + 1;
                    nCode := 1;
                END_IF;
            END_IF;
        END_IF;
    ELSE
        (* 遇零：封当前段，跳过该零字节，开新段 *)
        aOut[nCodeIdx] := INT_TO_BYTE(nCode);
        nCodeIdx := nOut;
        IF nOut >= nCap THEN
            bOverflow := TRUE;
            bStop := TRUE;
        ELSE
            aOut[nOut] := 1;
            nOut := nOut + 1;
            nCode := 1;
        END_IF;
    END_IF;
END_FOR;

IF NOT bOverflow THEN
    aOut[nCodeIdx] := INT_TO_BYTE(nCode);
    FC_DL_CobsEncode := nOut;
END_IF;

END_FUNCTION
