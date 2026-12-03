(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CobsDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : COBS 解码：按段码逐段搬移字节，并在段间补回被消除的 0x00。
 *                         输入假定为「定界符之间的完整一段」，不含首尾 0x00。段码为 0
 *                         或段码超出剩余字节都视为帧损坏，必须显式报错而不是静默产出
 *                         错位数据——错位数据会被上层当成合法载荷，比丢帧更危险。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Cheshire & Baker 1999 第 2 节解码
 *                         算法与 IEC 61131-3 第 3 版数组语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 返回载荷长度；bErr=TRUE 时返回值仅代表已解开的前缀，调用方
 *                         必须丢弃整帧（CRC 也无法挽救的错位）。输出容量 255 不足时置
 *                         bOverflow（COBS 编码下限保证正常帧不会触发）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn  : ARRAY[0..259] OF BYTE ｜ 去定界符后的编码段
// [IN   ] nLen : INT ｜ 段长度，0..260
// [IN_OUT] aOut : ARRAY[0..255] OF BYTE ｜ 还原载荷
// [OUT  ] bErr : BOOL ｜ 段码为 0 或段跨度越界
// [OUT  ] bOverflow : BOOL ｜ 输出容量不足
// [RET  ] 载荷长度 : INT
// 调用示例 / usage: nP := FC_DL_CobsDecode(aIn := aSeg, nLen := nSegLen, aOut := aPayload,
//   bErr => bE, bOverflow => bOF); IF NOT bE THEN fbCrcChk(bNew := TRUE); END_IF
// 扫描周期 / scan:  FUNCTION 无状态；按「一段一调用」使用，段边界由 0x00 切分器给出
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CobsDecode : INT
VAR_INPUT
    aIn  : ARRAY[0..259] OF BYTE;
    nLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..255] OF BYTE;
END_VAR
VAR_OUTPUT
    bErr      : BOOL;
    bOverflow : BOOL;
END_VAR
VAR
    i      : INT;
    nOut   : INT;
    nCode  : INT;
    j      : INT;
    bStop  : BOOL;
END_VAR

bErr := FALSE;
bOverflow := FALSE;
FC_DL_CobsDecode := 0;

IF (nLen <= 0) OR (nLen > 260) THEN
    bErr := TRUE;
    RETURN;
END_IF;

i := 0;
nOut := 0;
bStop := FALSE;

WHILE (i < nLen) AND (NOT bStop) DO
    nCode := BYTE_TO_INT(aIn[i]);
    i := i + 1;

    IF nCode = 0 THEN
        bErr := TRUE;
        bStop := TRUE;
    ELSE
        (* 段码 k 表示随后有 k-1 个数据字节 *)
        FOR j := 1 TO nCode - 1 DO
            IF bStop THEN
                EXIT;
            END_IF;
            IF i >= nLen THEN
                bErr := TRUE;                      (* 段跨度过长：帧被截断 *)
                bStop := TRUE;
            ELSIF nOut > 255 THEN
                bOverflow := TRUE;
                bStop := TRUE;
            ELSE
                aOut[nOut] := aIn[i];
                nOut := nOut + 1;
                i := i + 1;
            END_IF;
        END_FOR;

        (* 非末段：补回被消掉的 0x00 *)
        IF (NOT bStop) AND (i < nLen) THEN
            IF nOut > 255 THEN
                bOverflow := TRUE;
                bStop := TRUE;
            ELSE
                aOut[nOut] := 16#00;
                nOut := nOut + 1;
            END_IF;
        END_IF;
    END_IF;
END_WHILE;

FC_DL_CobsDecode := nOut;

END_FUNCTION
