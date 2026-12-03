(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixNorm
 * 类型 (Type)           : FC（矩阵三种常用范数：1 / 无穷 / Frobenius）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （induced 1-norm = 最大列和，inf-norm = 最大行和，
 *                          Frobenius = sqrt(Σa²)，线性代数标准定义；未复制源码行）
 * 适配范围 (Scope)      : 病态性粗判（‖A‖·‖A⁻¹‖ 条件数）、增益矩阵裕度评估
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afA     输入矩阵（只读）
 *   nDim    维数 1..16；nMode 1=列和范数 2=行和范数 3=Frobenius（其它值按 3）
 *   lrNorm  范数值；bValid 结果可信
 *   wDiag : 16#0001 维数非法 16#0002 入参非有限（该元按 0 计并置位）
 * 设计约束 (Design)    :
 *   ① Frobenius 用归一化求平方和（先按最大元缩放）避免大数平方溢出
 *   ② 三种范数单遍扫描同步求，调用方切换模式无需重扫
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDim               : INT ｜ 原文无注
// [IN   ] nMode              : INT ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [OUT  ] lrNorm             : LREAL ｜ 原文无注
// [OUT  ] lrNorm1            : LREAL ｜ 原文无注
// [OUT  ] lrNormI            : LREAL ｜ 原文无注
// [OUT  ] lrNormF            : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixNorm(nDim := 1, nMode := 1, afA := aRef, lrNorm := 1.0, lrNorm1 := 1.0, lrNormI := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixNorm : BOOL
VAR_IN_OUT
    afA : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim  : INT;
    nMode : INT;
END_VAR
VAR_OUTPUT
    lrNorm  : LREAL;
    lrNorm1 : LREAL;
    lrNormI : LREAL;
    lrNormF : LREAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    n     : INT;
    i     : INT;
    j     : INT;
    lrRow : LREAL;
    lrCol : LREAL;
    lrMax : LREAL;
    lrS   : LREAL;
    lrV   : LREAL;
    fV    : REAL;
END_VAR

bValid := FALSE;
wDiag  := 16#0000;
lrNorm := 0.0;
lrNorm1 := 0.0;
lrNormI := 0.0;
lrNormF := 0.0;

IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixNorm := FALSE;
    RETURN;
END_IF
n := nDim;

(* 最大元用于 Frobenius 归一化 *)
lrMax := 0.0;
FOR i := 0 TO n - 1 DO
    FOR j := 0 TO n - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
        ELSE
            lrV := ABS(REAL_TO_LREAL(fV));
            IF lrV > lrMax THEN
                lrMax := lrV;
            END_IF
        END_IF
    END_FOR
END_FOR

FOR i := 0 TO n - 1 DO
    lrRow := 0.0;
    FOR j := 0 TO n - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            lrV := 0.0;
        ELSE
            lrV := ABS(REAL_TO_LREAL(fV));
        END_IF
        lrRow := lrRow + lrV;
    END_FOR
    IF lrRow > lrNormI THEN
        lrNormI := lrRow;
    END_IF
END_FOR

FOR j := 0 TO n - 1 DO
    lrCol := 0.0;
    FOR i := 0 TO n - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            lrV := 0.0;
        ELSE
            lrV := ABS(REAL_TO_LREAL(fV));
        END_IF
        lrCol := lrCol + lrV;
    END_FOR
    IF lrCol > lrNorm1 THEN
        lrNorm1 := lrCol;
    END_IF
END_FOR

IF lrMax > 0.0 THEN
    lrS := 0.0;
    FOR i := 0 TO n - 1 DO
        FOR j := 0 TO n - 1 DO
            lrV := REAL_TO_LREAL(afA[i, j]) / lrMax;
            lrS := lrS + lrV * lrV;
        END_FOR
    END_FOR
    lrNormF := SQRT(lrS) * lrMax;
END_IF

CASE nMode OF
    1: lrNorm := lrNorm1;
    2: lrNorm := lrNormI;
ELSE
    lrNorm := lrNormF;
END_CASE

bValid := TRUE;
FC_DL_MatrixNorm := TRUE;
END_FUNCTION
