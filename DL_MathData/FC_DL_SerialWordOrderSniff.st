(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialWordOrderSniff
 * 类型 (Type)           : FC（通信：32 位跨寄存器字序自动识别 ABCD/CDAB/BADC/DCBA）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 同一个 32 位浮点，被不同厂家按四种字序摆进两个连续寄存器：
 *                         ABCD（高字低字节在前）、CDAB（字交换）、BADC（字节交换）、
 *                         DCBA（全反）。调试时"数值像天文数字/像 1e-38"就是字序错了，
 *                         但现场往往没有设备手册，只能靠试。本件用"一个已知工程量"
 *                         做参照：把四种假设都解出来，算相对误差，取误差最小者，
 *                         并给出置信判据（最优误差达标且与次优拉开 2 倍以上）。
 *                         现场价值：投运时用一个已知读数即可锁定字序，不必猜。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 754-2019 binary32 位域与
 *                         Modbus 应用协议规范（寄存器 16 位、字序由设备决定）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 参照值 rExpect 必须非零（相对误差判据）；为 0 时退化为
 *                         绝对误差，置信度不可信，bConfident 强制 FALSE。
 *                         输出 nOrder 即该设备的字序，后续可直接按此固定解析。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wA        : WORD  ｜ 首个寄存器（协议顺序在前）
// [IN   ] wB        : WORD  ｜ 第二个寄存器
// [IN   ] rExpect   : REAL  ｜ 现场已知的工程量参照值（如 25.5）
// [IN   ] rTolPct   : REAL  ｜ 判定为"命中"的相对误差上限（%），建议 0.5
// [OUT  ] nOrder    : INT   ｜ 0 ABCD 1 CDAB 2 BADC 3 DCBA，−1 无法判定
// [OUT  ] dwBest    : DWORD ｜ 按最优字序重组的 32 位字
// [OUT  ] rBest     : REAL  ｜ 最优字序解出的值
// [OUT  ] rBestErrPct : REAL ｜ 最优假设的相对误差（%）
// [OUT  ] rSecondErrPct : REAL ｜ 次优假设的相对误差（%）
// [OUT  ] bConfident: BOOL  ｜ 可放心采用（误差达标且与次优拉开）
// [OUT  ] bValid    : BOOL  ｜ 计算完成
// 调用示例 / usage: nRc := FC_DL_SerialWordOrderSniff(wA := wReg4001, wB := wReg4002,
//     rExpect := 25.5, rTolPct := 0.5, nOrder => nOrd, dwBest => dw32,
//     rBest => rGot, rBestErrPct => rE1, rSecondErrPct => rE2, bConfident => bOk,
//     bValid => bV);
//   IF bOk THEN 记"本设备字序 = nOrd"，之后按该字序固定解析 END_IF
// 扫描周期 / scan:   纯函数；仅投运标定或诊断时调用，不必每周期跑
// 运行环境 / env:   IEC 61131-3 标准 ST；DWORD 移位与字节拼装即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialWordOrderSniff : INT
VAR_INPUT
    wA      : WORD;
    wB      : WORD;
    rExpect : REAL;
    rTolPct : REAL;
END_VAR
VAR_OUTPUT
    nOrder       : INT;
    dwBest       : DWORD;
    rBest        : REAL;
    rBestErrPct  : REAL;
    rSecondErrPct: REAL;
    bConfident   : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    aCand  : ARRAY[0..3] OF DWORD;
    aErr   : ARRAY[0..3] OF REAL;
    dwSA   : DWORD;
    dwSB   : DWORD;
    dw     : DWORD;
    nTop   : INT;
    nExp   : INT;
    nMan   : DINT;
    rFrac  : REAL;
    rVal   : REAL;
    rErr   : REAL;
    i      : INT;
    k      : INT;
    nBest  : INT;
    rAbsExp: REAL;
END_VAR

FC_DL_SerialWordOrderSniff := 0;
nOrder := -1;
dwBest := 0;
rBest := 0.0;
rBestErrPct := 1.0E9;
rSecondErrPct := 1.0E9;
bConfident := FALSE;
bValid := FALSE;

IF rTolPct <= 0.0 THEN
    FC_DL_SerialWordOrderSniff := 1;
    RETURN;
END_IF

(* 1) 四个候选：字交换 + 字节交换的四种组合 *)
aCand[0] := SHL(WORD_TO_DWORD(wA), 16) OR WORD_TO_DWORD(wB);   (* ABCD *)
aCand[1] := SHL(WORD_TO_DWORD(wB), 16) OR WORD_TO_DWORD(wA);   (* CDAB *)
dwSA := SHL(WORD_TO_DWORD(wA AND 16#00FF), 8) OR SHR(WORD_TO_DWORD(wA), 8);
dwSB := SHL(WORD_TO_DWORD(wB AND 16#00FF), 8) OR SHR(WORD_TO_DWORD(wB), 8);
aCand[2] := SHL(dwSA, 16) OR dwSB;                             (* BADC *)
aCand[3] := SHL(dwSB, 16) OR dwSA;                             (* DCBA *)

(* 2) 逐假设解码（就地展开 binary32 位域，避免跨 FC 依赖）并算相对误差 *)
rAbsExp := ABS(rExpect);
FOR i := 0 TO 3 DO
    dw := aCand[i];
    nTop := DWORD_TO_INT(SHR(dw, 23));
    IF nTop >= 256 THEN
        nExp := nTop - 256;
    ELSE
        nExp := nTop;
    END_IF
    nMan := DWORD_TO_DINT(SHR(SHL(dw, 9), 9));
    rFrac := DINT_TO_REAL(nMan) / 8388608.0;

    IF nExp = 255 THEN
        rVal := 0.0;
        rErr := 1.0E9;                       (* NaN/无穷：直接淘汰 *)
    ELSE
        IF nExp = 0 THEN
            rVal := rFrac * EXPT(2.0, -126.0);
        ELSE
            rVal := (1.0 + rFrac) * EXPT(2.0, INT_TO_REAL(nExp - 127));
        END_IF
        IF nTop >= 256 THEN
            rVal := -rVal;
        END_IF
        IF rAbsExp > 1.0E-6 THEN
            rErr := ABS(rVal - rExpect) / rAbsExp * 100.0;
        ELSE
            rErr := ABS(rVal - rExpect) * 100.0;
        END_IF
    END_IF
    aErr[i] := rErr;
END_FOR

(* 3) 取最优 *)
nBest := 0;
rBestErrPct := aErr[0];
FOR i := 1 TO 3 DO
    IF aErr[i] < rBestErrPct THEN
        rBestErrPct := aErr[i];
        nBest := i;
    END_IF
END_FOR

(* 4) 取次优：跳过最优下标，比较其余三个 *)
rSecondErrPct := 1.0E9;
FOR k := 0 TO 3 DO
    IF k <> nBest THEN
        IF aErr[k] < rSecondErrPct THEN
            rSecondErrPct := aErr[k];
        END_IF
    END_IF
END_FOR

dwBest := aCand[nBest];
nOrder := nBest;

(* 5) 按最优字序回读真实值（绝不能用参照值冒充结果） *)
dw := dwBest;
nTop := DWORD_TO_INT(SHR(dw, 23));
IF nTop >= 256 THEN
    nExp := nTop - 256;
ELSE
    nExp := nTop;
END_IF
nMan := DWORD_TO_DINT(SHR(SHL(dw, 9), 9));
rFrac := DINT_TO_REAL(nMan) / 8388608.0;
IF nExp = 255 THEN
    rBest := 0.0;
ELSIF nExp = 0 THEN
    rBest := rFrac * EXPT(2.0, -126.0);
ELSE
    rBest := (1.0 + rFrac) * EXPT(2.0, INT_TO_REAL(nExp - 127));
END_IF
IF (nTop >= 256) AND (nExp < 255) THEN
    rBest := -rBest;
END_IF

(* 6) 置信判据：误差达标 + 与次优至少拉开 2 倍（含 0 误差的特殊情形） *)
IF (rBestErrPct <= rTolPct) AND (rAbsExp > 1.0E-6) THEN
    IF rBestErrPct = 0.0 THEN
        bConfident := (rSecondErrPct > rTolPct);
    ELSE
        bConfident := (rSecondErrPct > 2.0 * rBestErrPct) AND (rSecondErrPct > rTolPct);
    END_IF
END_IF

bValid := TRUE;

END_FUNCTION
