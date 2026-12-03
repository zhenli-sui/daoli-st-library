(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialHalfFloatConvert
 * 类型 (Type)           : FC（通信：binary16 半精度 ↔ REAL 双向转换）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 电量、温度、阀位这类"只要两三位小数"的量大点位，很多
 *                         无线/总线设备改用 binary16（半精度，1+5+10 位）压缩报文，
 *                         一帧能多塞一倍点位。但半精度只有 11 位有效位、阶码仅
 *                         5 位（量程约 6e-5~65504），直接套单精度解析会得到
 *                         "数不对但看着像数"的结果。本件双向转换：解半精度时按
 *                         偏置 15 还原并识别非规格化；编半精度时先判溢出（饱和为
 *                         无穷）、再判欠位（刷零并置标志，因为半精度多用于显示量，
 *                         刷零比带非规格化更安全），并给出舍入是否精确。
 *                         现场价值：压缩报文的点位可直接接入，不必造中间软元件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 754-2019 第 3.6 节
 *                         （binary16 格式）与第 5.4 节（转换与舍入）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nDir=0 解（读 wHalf → rOut），此时 rIn 不用；
 *                         nDir=1 编（读 rIn → 写 wOut），此时 wHalf 不用。
 *                         半精度最小值 5.96e-8（非规格化），最大 65504。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nDir       : INT   ｜ 0 半精度→REAL，1 REAL→半精度
// [IN   ] wHalf      : WORD  ｜ 半精度原始字（nDir=0 使用）
// [IN   ] rIn        : REAL  ｜ 待编码值（nDir=1 使用）
// [OUT  ] rOut       : REAL  ｜ 解码结果（nDir=0）
// [OUT  ] wOut       : WORD  ｜ 编码结果（nDir=1）
// [OUT  ] nClass     : INT   ｜ 0 零 1 非规格化 2 规格化 3 溢出/无穷 4 NaN
// [OUT  ] bExact     : BOOL  ｜ 编码时值可被 binary16 精确表示
// [OUT  ] bFlushed   : BOOL  ｜ 编码时欠位被刷零（精度已损失，需上层知晓）
// [OUT  ] bValid     : BOOL  ｜ 转换可交付
// 调用示例 / usage: nRc := FC_DL_SerialHalfFloatConvert(nDir := 0,
//     wHalf := wPayload, rIn := 0.0, rOut => rTemp, wOut => wDummy,
//     nClass => nCls, bExact => bEx, bFlushed => bFl, bValid => bOk);
//   编码侧：nRc := FC_DL_SerialHalfFloatConvert(nDir := 1, wHalf := 0,
//     rIn := rValvePos, rOut => rDummy, wOut => wTx, ...);
// 扫描周期 / scan:   纯函数；批量点位可在同一周期内多次调用，单次 ≤2 个循环
// 运行环境 / env:   IEC 61131-3 标准 ST；WORD↔DWORD 与移位即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialHalfFloatConvert : INT
VAR_INPUT
    nDir  : INT;
    wHalf : WORD;
    rIn   : REAL;
END_VAR
VAR_OUTPUT
    rOut     : REAL;
    wOut     : WORD;
    nClass   : INT;
    bExact   : BOOL;
    bFlushed : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    dw     : DWORD;
    nTop   : INT;
    nExp   : INT;
    nMan   : DINT;
    rAbs   : REAL;
    rMan   : REAL;
    rDelta : REAL;
    nE     : INT;
    nOut   : INT;
    bNeg   : BOOL;
END_VAR

FC_DL_SerialHalfFloatConvert := 0;
rOut := 0.0;
wOut := 0;
nClass := 0;
bExact := FALSE;
bFlushed := FALSE;
bValid := FALSE;

IF nDir = 0 THEN
    (* ---------------- 解码：1 符号 + 5 阶（偏置 15） + 10 尾数 ---------------- *)
    dw := WORD_TO_DWORD(wHalf);
    nTop := DWORD_TO_INT(SHR(dw, 10));          (* 6 位 = 符号 + 5 位阶 *)
    IF nTop >= 32 THEN
        bNeg := TRUE;
        nExp := nTop - 32;
    ELSE
        bNeg := FALSE;
        nExp := nTop;
    END_IF
    nMan := DWORD_TO_DINT(SHR(SHL(dw, 22), 22)); (* 清掉高 22 位，留 10 位尾数 *)

    IF nExp = 31 THEN
        IF nMan = 0 THEN
            nClass := 3;
        ELSE
            nClass := 4;
        END_IF
        rOut := 0.0;
        bValid := TRUE;
    ELSIF nExp = 0 THEN
        IF nMan = 0 THEN
            nClass := 0;
            rOut := 0.0;
        ELSE
            nClass := 1;
            rOut := (DINT_TO_REAL(nMan) / 1024.0) * EXPT(2.0, -14.0);
        END_IF
        bValid := TRUE;
    ELSE
        nClass := 2;
        rOut := (1.0 + DINT_TO_REAL(nMan) / 1024.0) * EXPT(2.0, INT_TO_REAL(nExp - 15));
        bValid := TRUE;
    END_IF
    IF bNeg AND (nClass <= 2) THEN
        rOut := -rOut;
    END_IF

ELSE
    (* ---------------- 编码：先规格化，再判溢出/欠位 ---------------- *)
    IF rIn <> rIn THEN
        nClass := 4;
        wOut := 16#7E00;
        bValid := FALSE;
        FC_DL_SerialHalfFloatConvert := 2;
        RETURN;
    END_IF

    bNeg := (rIn < 0.0);
    rAbs := ABS(rIn);

    IF rAbs = 0.0 THEN
        nClass := 0;
        wOut := 0;
        bExact := TRUE;
        bValid := TRUE;
        RETURN;
    END_IF

    nE := 0;
    WHILE (rAbs >= 2.0) AND (nE < 100) DO
        rAbs := rAbs / 2.0;
        nE := nE + 1;
    END_WHILE
    WHILE (rAbs < 1.0) AND (nE > -100) DO
        rAbs := rAbs * 2.0;
        nE := nE - 1;
    END_WHILE

    IF nE > 15 THEN
        nClass := 3;                            (* 饱和为无穷，不回绕 *)
        wOut := 16#7C00;
        IF bNeg THEN
            wOut := wOut OR 16#8000;
        END_IF
        bValid := TRUE;
        FC_DL_SerialHalfFloatConvert := 3;
        RETURN;
    END_IF

    IF nE < -14 THEN
        (* 半精度非规格化可表示到 2^-24；更小则刷零并置标志 *)
        IF nE < -24 THEN
            nClass := 0;
            wOut := 0;
            IF bNeg THEN
                wOut := 16#8000;
            END_IF
            bFlushed := TRUE;
            bValid := TRUE;
            FC_DL_SerialHalfFloatConvert := 4;
            RETURN;
        END_IF
        rMan := rAbs * EXPT(2.0, INT_TO_REAL(nE + 24));
        nOut := 0;
        nClass := 1;
    ELSE
        rMan := (rAbs - 1.0) * 1024.0;
        nOut := nE + 15;
        nClass := 2;
    END_IF

    nMan := REAL_TO_DINT(rMan);
    rDelta := rMan - DINT_TO_REAL(nMan);
    IF rDelta > 0.5 THEN
        nMan := nMan + 1;
    ELSIF rDelta = 0.5 THEN
        IF (nMan MOD 2) <> 0 THEN
            nMan := nMan + 1;
        END_IF
    END_IF

    (* 非规格化结果被舍入成 0：值已丢失，必须置刷零标志，不能静默返 0 *)
    IF (nOut = 0) AND (nMan = 0) THEN
        bFlushed := TRUE;
    END_IF

    IF nMan >= 1024 THEN
        nMan := 0;
        nOut := nOut + 1;
        IF nOut >= 31 THEN
            nClass := 3;
            wOut := 16#7C00;
            IF bNeg THEN
                wOut := wOut OR 16#8000;
            END_IF
            bValid := TRUE;
            FC_DL_SerialHalfFloatConvert := 3;
            RETURN;
        END_IF
    END_IF

    wOut := DWORD_TO_WORD(SHL(INT_TO_DWORD(nOut), 10) OR DINT_TO_DWORD(nMan));
    IF bNeg THEN
        wOut := wOut OR 16#8000;
    END_IF
    bExact := (rDelta = 0.0);
    bValid := TRUE;
END_IF

END_FUNCTION
