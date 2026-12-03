(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixSolve
 * 类型 (Type)           : FC（线性方程组 A·x = b，LU 部分主元前代回代）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （LU decomposition with partial pivoting + forward/
 *                          backward substitution，数值分析教科书标准算法；
 *                          未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；与 FC_DL_MatrixInverse 的差别是本件求
 *                         单右端项解，复杂度 O(n^3/3) 而非 O(n^3)，大 n 更快
 * 适配范围 (Scope)      : 多变量解耦（相对增益矩阵）、静态工作点求解、最小二乘正规方程
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afA    系数矩阵（只读，内部复制，不改原值）；nDim 维数 1..16
 *   afB    右端向量（长度 nDim 有效）
 *   afX    解向量；lrResid 代回残差无穷范数；bValid 解可信
 *   wDiag : 16#0001 维数非法 16#0002 入参非有限 16#0008 矩阵奇异（主元 < tol）
 * 设计约束 (Design)    :
 *   ① 部分主元消元抑制增长因子；主元阈值按矩阵最大元相对给出（1E-12 * maxabs）
 *   ② 奇异时不返回伪解（afX 全置 0，bValid=FALSE），下游不会拿到 Inf
 *   ③ 残差 ‖A·x - b‖∞ 代回校验，量化数值质量（现场可据此判是否需换算法）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDim               : INT ｜ 原文无注
// [INOUT] afA                : ARRAY[0..15, 0..15] OF REAL ｜ 原文无注
// [INOUT] afB                : ARRAY[0..15] OF REAL ｜ 原文无注
// [OUT  ] afX                : ARRAY[0..15] OF REAL ｜ 原文无注
// [OUT  ] lrResid            : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MatrixSolve(nDim := 1, afA := aRef, afB := aRef, afX := aRef, lrResid := 1.0, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MatrixSolve : BOOL
VAR_IN_OUT
    afA : ARRAY[0..15, 0..15] OF REAL;
    afB : ARRAY[0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim : INT;
END_VAR
VAR_OUTPUT
    afX     : ARRAY[0..15] OF REAL;
    lrResid : LREAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    afM   : ARRAY[0..15, 0..15] OF LREAL;
    afR   : ARRAY[0..15] OF LREAL;
    aiP   : ARRAY[0..15] OF INT;
    n     : INT;
    i     : INT;
    j     : INT;
    k     : INT;
    p     : INT;
    iT    : INT;
    lrMax : LREAL;
    lrPiv : LREAL;
    lrAbs : LREAL;
    lrF   : LREAL;
    lrS   : LREAL;
    lrTol : LREAL;
    fV    : REAL;
END_VAR

bValid  := FALSE;
wDiag   := 16#0000;
lrResid := 0.0;
FOR i := 0 TO 15 DO
    afX[i] := 0.0;
END_FOR

IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixSolve := FALSE;
    RETURN;
END_IF
n := nDim;

lrMax := 0.0;
FOR i := 0 TO n - 1 DO
    fV := afB[i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
        afR[i] := 0.0;
    ELSE
        afR[i] := REAL_TO_LREAL(fV);
    END_IF
    FOR j := 0 TO n - 1 DO
        fV := afA[i, j];
        IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
            wDiag := wDiag OR 16#0002;
            afM[i, j] := 0.0;
        ELSE
            afM[i, j] := REAL_TO_LREAL(fV);
            IF ABS(afM[i, j]) > lrMax THEN
                lrMax := ABS(afM[i, j]);
            END_IF
        END_IF
    END_FOR
    aiP[i] := i;
END_FOR

IF lrMax <= 0.0 THEN
    wDiag := wDiag OR 16#0008;
    FC_DL_MatrixSolve := FALSE;
    RETURN;
END_IF
lrTol := lrMax * 1.0E-12;

(* ---- 带行交换的 LU 分解（原地） ---- *)
FOR k := 0 TO n - 2 DO
    p := k;
    lrPiv := ABS(afM[k, k]);
    FOR i := k + 1 TO n - 1 DO
        lrAbs := ABS(afM[i, k]);
        IF lrAbs > lrPiv THEN
            lrPiv := lrAbs;
            p := i;
        END_IF
    END_FOR
    IF lrPiv <= lrTol THEN
        wDiag := wDiag OR 16#0008;
        FC_DL_MatrixSolve := FALSE;
        RETURN;
    END_IF
    IF p <> k THEN
        FOR j := 0 TO n - 1 DO
            lrS := afM[k, j];
            afM[k, j] := afM[p, j];
            afM[p, j] := lrS;
        END_FOR
        lrS := afR[k];
        afR[k] := afR[p];
        afR[p] := lrS;
        iT := aiP[k];
        aiP[k] := aiP[p];
        aiP[p] := iT;
    END_IF
    FOR i := k + 1 TO n - 1 DO
        lrF := afM[i, k] / afM[k, k];
        afM[i, k] := lrF;
        IF lrF <> 0.0 THEN
            FOR j := k + 1 TO n - 1 DO
                afM[i, j] := afM[i, j] - lrF * afM[k, j];
            END_FOR
            afR[i] := afR[i] - lrF * afR[k];
        END_IF
    END_FOR
END_FOR

IF ABS(afM[n - 1, n - 1]) <= lrTol THEN
    wDiag := wDiag OR 16#0008;
    FC_DL_MatrixSolve := FALSE;
    RETURN;
END_IF

(* ---- 回代（升序外层 + 反向索引，规避本编译器的 DOWNTO 缺失） ---- *)
FOR k := 0 TO n - 1 DO
    i := n - 1 - k;
    lrS := afR[i];
    FOR j := i + 1 TO n - 1 DO
        lrS := lrS - afM[i, j] * afR[j];
    END_FOR
    IF afM[i, i] = 0.0 THEN
        wDiag := wDiag OR 16#0008;
        FC_DL_MatrixSolve := FALSE;
        RETURN;
    END_IF
    afR[i] := lrS / afM[i, i];
END_FOR

(* ---- 代回残差 ---- *)
lrMax := 0.0;
FOR i := 0 TO n - 1 DO
    lrS := 0.0;
    FOR j := 0 TO n - 1 DO
        lrS := lrS + REAL_TO_LREAL(afA[i, j]) * afR[j];
    END_FOR
    lrS := ABS(lrS - REAL_TO_LREAL(afB[i]));
    IF lrS > lrMax THEN
        lrMax := lrS;
    END_IF
END_FOR
lrResid := lrMax;

FOR i := 0 TO n - 1 DO
    IF afR[i] > 1.0E30 THEN
        afX[i] := 1.0E30;
    ELSIF afR[i] < -1.0E30 THEN
        afX[i] := -1.0E30;
    ELSE
        afX[i] := LREAL_TO_REAL(afR[i]);
    END_IF
END_FOR

bValid := TRUE;
FC_DL_MatrixSolve := TRUE;
END_FUNCTION
