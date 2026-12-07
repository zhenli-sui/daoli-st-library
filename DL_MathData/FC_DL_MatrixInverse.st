(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixInverse
 * 类型 (Type)           : FC（实方阵求逆 · 全主元 Gauss-Jordan）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Gauss-Jordan elimination with partial pivoting 标准式，
 *                          线性代数教科书；未复制任何 C/Fortran 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；与 FC_DL_MatrixDet 同一数值口径
 *                         （奇异判据同为 1E-12）
 * 适配范围 (Scope)      : 坐标系逆变换、解耦矩阵求逆、标定矩阵反算
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afA     输入方阵（只读，内部复制）
 *   afInv   逆矩阵结果（=afA 时先复制，不会读到已覆盖元素）
 *   nDim    实际维数 1..16，越界 → wDiag=16#0001
 *   wDiag : 16#0001 维数非法 16#0002 入参非有限 16#0008 奇异不可逆
 * 设计约束 (Design)     :
 *   ① 增广矩阵 [A | I] 同步行变换，主元列部分选主元
 *   ② 奇异不强行求逆：直接返回 FALSE，afInv 保持调用方原值
 *   ③ 结果单元溢出（>1E30）置 16#0004 并钳位，防 Inf 传播
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDim               : INT ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [INOUT] afInv              : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixInverse(nDim := 1, afA := aRef, afInv := aRef, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixInverse : BOOL
VAR_IN_OUT
    afA   : ARRAY[0..15, 0..15] OF REAL;
    afInv : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim : INT;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    afM  : ARRAY[0..15, 0..15] OF LREAL;
    afI  : ARRAY[0..15, 0..15] OF LREAL;
    i    : INT;
    j    : INT;
    k    : INT;
    p    : INT;
    n    : INT;
    lrAbs : LREAL;
    lrTmp : LREAL;
    lrF   : LREAL;
    fV    : REAL;
    bSing : BOOL;
END_VAR

bValid := FALSE;
wDiag  := 16#0000;
bSing  := FALSE;

IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixInverse := FALSE;
    RETURN;
END_IF
n := nDim;

FOR i := 0 TO n - 1 DO
    FOR j := 0 TO n - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
            afM[i, j] := 0.0;
        ELSE
            afM[i, j] := REAL_TO_LREAL(fV);
        END_IF
        IF i = j THEN
            afI[i, j] := 1.0;
        ELSE
            afI[i, j] := 0.0;
        END_IF
    END_FOR
END_FOR

FOR k := 0 TO n - 1 DO
    IF NOT bSing THEN
        (* 部分选主元 *)
        p := k;
        lrTmp := afM[k, k];
        IF lrTmp < 0.0 THEN
            lrAbs := -lrTmp;
        ELSE
            lrAbs := lrTmp;
        END_IF
        FOR i := k + 1 TO n - 1 DO
            lrTmp := afM[i, k];
            IF lrTmp < 0.0 THEN
                lrTmp := -lrTmp;
            END_IF
            IF lrTmp > lrAbs THEN
                lrAbs := lrTmp;
                p := i;
            END_IF
        END_FOR

        IF lrAbs < 1.0E-12 THEN
            bSing := TRUE;
        ELSE
            IF p <> k THEN
                FOR j := 0 TO n - 1 DO
                    lrTmp := afM[k, j];
                    afM[k, j] := afM[p, j];
                    afM[p, j] := lrTmp;
                    lrTmp := afI[k, j];
                    afI[k, j] := afI[p, j];
                    afI[p, j] := lrTmp;
                END_FOR
            END_IF
            (* 主元行归一 *)
            lrF := afM[k, k];
            FOR j := 0 TO n - 1 DO
                afM[k, j] := afM[k, j] / lrF;
                afI[k, j] := afI[k, j] / lrF;
            END_FOR
            (* 消去其余各行同列 *)
            FOR i := 0 TO n - 1 DO
                IF i <> k THEN
                    lrF := afM[i, k];
                    IF (lrF > 1.0E-15) OR (lrF < -1.0E-15) THEN
                        FOR j := 0 TO n - 1 DO
                            afM[i, j] := afM[i, j] - lrF * afM[k, j];
                            afI[i, j] := afI[i, j] - lrF * afI[k, j];
                        END_FOR
                    END_IF
                END_IF
            END_FOR
        END_IF
    END_IF
END_FOR

IF bSing THEN
    wDiag := wDiag OR 16#0008;
    bValid := FALSE;
ELSE
    FOR i := 0 TO n - 1 DO
        FOR j := 0 TO n - 1 DO
            lrTmp := afI[i, j];
            IF (lrTmp > 1.0E30) OR (lrTmp < -1.0E30) THEN
                wDiag := wDiag OR 16#0004;
                IF lrTmp > 0.0 THEN
                    afInv[i, j] := 1.0E30;
                ELSE
                    afInv[i, j] := -1.0E30;
                END_IF
            ELSE
                afInv[i, j] := LREAL_TO_REAL(lrTmp);
            END_IF
        END_FOR
    END_FOR
    bValid := TRUE;
END_IF

FC_DL_MatrixInverse := bValid;
END_FUNCTION
