(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixDet
 * 类型 (Type)           : FC（实方阵行列式 · 部分主元高斯消元）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Gaussian elimination with partial pivoting，线性代数
 *                          教科书标准算法；未复制任何 C/Fortran 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含（仅用标准 IEC 多维数组与 LREAL）
 * 适配范围 (Scope)      : 线性方程组可解性判定、坐标变换可逆性检查、
 *                         控制增益矩阵稳定性前置检查（det≠0 才可求逆）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（多维数组 + FOR 为标准特性）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afA   待求行列式的方阵（只读使用，内部复制，不改原值）
 *   nDim  实际维数 1..16；越界视为参数错误（bValid=FALSE, wDiag=16#0001）
 *   lrDet 行列式值；bValid 结果可信；wDiag 诊断位
 *   wDiag : 16#0001 维数非法 16#0002 入参含 NaN/溢出 16#0008 矩阵奇异
 * 设计约束 (Design)     :
 *   ① 部分主元（列绝对值最大行交换）抑制消元过程中的数值放大
 *   ② 主元绝对值 < 1E-12 判奇异，不强行除零（避免 Inf 污染下游）
 *   ③ 全流程 LREAL 累加，16 阶最多 16 次乘加，双精度余量充足
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
FUNCTION FC_DL_MatrixDet : BOOL
VAR_IN_OUT
    afA : ARRAY[0..15, 0..15] OF REAL;
END_VAR
VAR_INPUT
    nDim : INT;
END_VAR
VAR_OUTPUT
    lrDet  : LREAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    afM    : ARRAY[0..15, 0..15] OF LREAL;
    i      : INT;
    j      : INT;
    k      : INT;
    p      : INT;
    n      : INT;
    lrPiv  : LREAL;
    lrAbs  : LREAL;
    lrTmp  : LREAL;
    lrF    : LREAL;
    lrSgn  : LREAL;
    fV     : REAL;
    bSing  : BOOL;
END_VAR

lrDet  := 0.0;
bValid := FALSE;
wDiag  := 16#0000;
bSing  := FALSE;

(* ---- 维数与入参校验 ---- *)
IF (nDim < 1) OR (nDim > 16) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_MatrixDet := FALSE;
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
    END_FOR
END_FOR

lrSgn := 1.0;

(* ---- 前向消元：逐个主元列 ---- *)
FOR k := 0 TO n - 2 DO
    IF NOT bSing THEN
        (* 选列主元：k..n-1 行中 |afM[i,k]| 最大者 *)
        p := k;
        lrPiv := afM[k, k];
        IF lrPiv < 0.0 THEN
            lrAbs := -lrPiv;
        ELSE
            lrAbs := lrPiv;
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
            (* 行交换 + 符号翻转 *)
            IF p <> k THEN
                FOR j := k TO n - 1 DO
                    lrTmp := afM[k, j];
                    afM[k, j] := afM[p, j];
                    afM[p, j] := lrTmp;
                END_FOR
                lrSgn := -lrSgn;
            END_IF
            (* 消去 k 列下方 *)
            FOR i := k + 1 TO n - 1 DO
                lrF := afM[i, k] / afM[k, k];
                IF lrF <> 0.0 THEN
                    FOR j := k TO n - 1 DO
                        afM[i, j] := afM[i, j] - lrF * afM[k, j];
                    END_FOR
                END_IF
            END_FOR
        END_IF
    END_IF
END_FOR

IF bSing OR (afM[n - 1, n - 1] < 1.0E-12 AND afM[n - 1, n - 1] > -1.0E-12) THEN
    wDiag := wDiag OR 16#0008;
    lrDet := 0.0;
    bValid := FALSE;
ELSE
    (* 上三角对角连乘（含符号） *)
    lrDet := lrSgn;
    FOR k := 0 TO n - 1 DO
        lrDet := lrDet * afM[k, k];
    END_FOR
    bValid := TRUE;
END_IF

FC_DL_MatrixDet := bValid;
END_FUNCTION
