(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixRank
 * 类型 (Type)           : FC（矩阵秩：列主元行阶梯化 + 相对容差判定）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （rank via Gaussian elimination with column pivoting，
 *                          数值线性代数标准算法；未复制任何源码行）
 * 适配范围 (Scope)      : 冗余传感器识别、可观测性判定、约束方程组独立性检查
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afA      输入矩阵（只读）；nRows/nCols 实际行列数（各 1..16）
 *   fRelTol  相对容差（默认 1E-9，按矩阵最大元缩放），<=0 时取 1E-9
 *   nRank    数值秩；bFullRank 是否满秩（min(nRows,nCols)）
 *   wDiag : 16#0001 维数非法 16#0002 入参非有限 16#0004 全零矩阵（秩 0）
 * 设计约束 (Design)    :
 *   ① 容差相对最大元给出，避免量纲差异导致的误判（绝对容差在工程数据上不可用）
 *   ② 只做行阶梯不回溯，秩即非零行数，复杂度 O(r·c·min(r,c))
 *   ③ 全零矩阵单列判定，rank=0 且置诊断位，不返回「满秩」假象
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nRows              : INT ｜ 原文无注
// [IN   ] nCols              : INT ｜ 原文无注
// [IN   ] fRelTol            : REAL := 1.0E-9 ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [OUT  ] nRank              : INT ｜ 原文无注
// [OUT  ] bFullRank          : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixRank(nRows := 1, nCols := 1, fRelTol := 1.0, afA := aRef, nRank := 1, bFullRank := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixRank : BOOL
VAR_IN_OUT
    afA : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nRows  : INT;
    nCols  : INT;
    fRelTol: REAL := 1.0E-9;
END_VAR
VAR_OUTPUT
    nRank    : INT;
    bFullRank: BOOL;
    wDiag    : WORD;
END_VAR
VAR
    afM   : ARRAY[0..15, 0..15] OF LREAL;
    r     : INT;
    c     : INT;
    i     : INT;
    j     : INT;
    k     : INT;
    p     : INT;
    lrMax : LREAL;
    lrPiv : LREAL;
    lrAbs : LREAL;
    lrTol : LREAL;
    lrF   : LREAL;
    lrS   : LREAL;
    fV    : REAL;
    fT    : REAL;
    bAny  : BOOL;
END_VAR

nRank    := 0;
bFullRank := FALSE;
wDiag    := 16#0000;

IF (nRows < 1) OR (nRows > 16) OR (nCols < 1) OR (nCols > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixRank := FALSE;
    RETURN;
END_IF

lrTol := ABS(fRelTol);
IF lrTol <= 0.0 THEN
    lrTol := 1.0E-9;
END_IF

lrMax := 0.0;
bAny  := FALSE;
FOR i := 0 TO nRows - 1 DO
    FOR j := 0 TO nCols - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
            afM[i, j] := 0.0;
        ELSE
            afM[i, j] := REAL_TO_LREAL(fV);
            IF ABS(afM[i, j]) > lrMax THEN
                lrMax := ABS(afM[i, j]);
            END_IF
            IF afM[i, j] <> 0.0 THEN
                bAny := TRUE;
            END_IF
        END_IF
    END_FOR
END_FOR

IF NOT bAny THEN
    wDiag := wDiag OR 16#0004;
    FC_DL_MatrixRank := TRUE;
    RETURN;
END_IF
lrTol := lrTol * lrMax;
IF lrTol <= 0.0 THEN
    lrTol := 1.0E-12;
END_IF

r := 0;
c := 0;
WHILE (r < nRows) AND (c < nCols) DO
    p := r;
    lrPiv := 0.0;
    FOR i := r TO nRows - 1 DO
        lrAbs := ABS(afM[i, c]);
        IF lrAbs > lrPiv THEN
            lrPiv := lrAbs;
            p := i;
        END_IF
    END_FOR
    IF lrPiv <= lrTol THEN
        c := c + 1;                      (* 该列全零，跳到下一列 *)
    ELSE
        IF p <> r THEN
            FOR j := 0 TO nCols - 1 DO
                lrS := afM[r, j];
                afM[r, j] := afM[p, j];
                afM[p, j] := lrS;
            END_FOR
        END_IF
        FOR i := r + 1 TO nRows - 1 DO
            lrF := afM[i, c] / afM[r, c];
            IF lrF <> 0.0 THEN
                FOR j := c TO nCols - 1 DO
                    afM[i, j] := afM[i, j] - lrF * afM[r, j];
                END_FOR
            END_IF
        END_FOR
        r := r + 1;
        c := c + 1;
    END_IF
END_WHILE

nRank := r;
IF nRows < nCols THEN
    bFullRank := (nRank >= nRows);
ELSE
    bFullRank := (nRank >= nCols);
END_IF

FC_DL_MatrixRank := TRUE;
END_FUNCTION
