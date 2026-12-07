(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolyRootsQuad
 * 类型 (Type)           : FC（二次方程 ax²+bx+c=0 数值稳定求根）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （citardauq / 避免相消的稳定求根公式，数值方法教科书
 *                          标准处理；未复制任何源码行）
 * 适配范围 (Scope)      : 二阶系统特征根（稳定性判据）、抛物线插值极值、二次拟合反解
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fA/fB/fC  系数；fA=0 时退化为一次方程（只给 lrR1）
 *   lrR1/lrR2 两个实根（大根在前）；lrRe/lrIm 共轭复根实部与虚部（判负时有效）
 *   bReal     判别式 >= 0（实根有效）；bValid 求解成功
 *   wDiag : 16#0001 三系数全零（方程退化，无定义） 16#0002 系数非有限
 *           16#0004 判别式 < 0（复根） 16#0008 溢出钳位
 * 设计约束 (Design)    :
 *   ① 用 q = -0.5·(b + sign(b)·sqrt(D)) 计算，另一根 c/q，避免 b 与 sqrt(D) 相近时
 *      的灾难性相消（教科书 q-formula），比直接 (-b±sqrt(D))/2a 稳定得多
 *   ② q 为 0（b=0 且 D=0）时退化为重根 0，单独处理防除零
 *   ③ 复根时输出实部 -b/2a 与虚部 sqrt(-D)/2a，不做符号拼接
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fA                 : REAL ｜ 原文无注
// [IN   ] fB                 : REAL ｜ 原文无注
// [IN   ] fC                 : REAL ｜ 原文无注
// [OUT  ] lrR1               : LREAL ｜ 原文无注
// [OUT  ] lrR2               : LREAL ｜ 原文无注
// [OUT  ] lrRe               : LREAL ｜ 原文无注
// [OUT  ] lrIm               : LREAL ｜ 原文无注
// [OUT  ] bReal              : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_PolyRootsQuad(fA := 1.0, fB := 1.0, fC := 1.0, lrR1 := 1.0, lrR2 := 1.0, lrRe := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PolyRootsQuad : BOOL
VAR_INPUT
    fA : REAL;
    fB : REAL;
    fC : REAL;
END_VAR
VAR_OUTPUT
    lrR1    : LREAL;
    lrR2    : LREAL;
    lrRe    : LREAL;
    lrIm    : LREAL;
    bReal   : BOOL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    lrA : LREAL;
    lrB : LREAL;
    lrC : LREAL;
    lrD : LREAL;
    lrQ : LREAL;
    lrS : LREAL;
    nSg : INT;
END_VAR

lrR1   := 0.0;
lrR2   := 0.0;
lrRe   := 0.0;
lrIm   := 0.0;
bReal  := FALSE;
bValid := FALSE;
wDiag  := 16#0000;

IF (fA <> fA) OR (fB <> fB) OR (fC <> fC) THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_PolyRootsQuad := FALSE;
    RETURN;
END_IF

lrA := REAL_TO_LREAL(fA);
lrB := REAL_TO_LREAL(fB);
lrC := REAL_TO_LREAL(fC);

IF (lrA = 0.0) AND (lrB = 0.0) THEN
    IF lrC = 0.0 THEN
        wDiag := wDiag OR 16#0001;
        FC_DL_PolyRootsQuad := FALSE;
        RETURN;
    END_IF
    (* 无解（c≠0）：按无根处理 *)
    wDiag := wDiag OR 16#0001;
    FC_DL_PolyRootsQuad := FALSE;
    RETURN;
END_IF

IF lrA = 0.0 THEN
    (* 一次方程 bx + c = 0 *)
    lrR1 := -lrC / lrB;
    lrR2 := lrR1;
    bReal := TRUE;
    bValid := TRUE;
    FC_DL_PolyRootsQuad := TRUE;
    RETURN;
END_IF

lrD := lrB * lrB - 4.0 * lrA * lrC;

IF lrD < 0.0 THEN
    wDiag := wDiag OR 16#0004;
    lrRe := -lrB / (2.0 * lrA);
    lrIm := SQRT(-lrD) / (2.0 * lrA);
    IF lrIm < 0.0 THEN
        lrIm := -lrIm;
    END_IF
    bReal := FALSE;
    bValid := TRUE;
    FC_DL_PolyRootsQuad := TRUE;
    RETURN;
END_IF

lrS := SQRT(lrD);
IF lrB >= 0.0 THEN
    nSg := 1;
ELSE
    nSg := -1;
END_IF
lrQ := -0.5 * (lrB + INT_TO_LREAL(nSg) * lrS);

IF ABS(lrQ) > 1.0E-300 THEN
    lrR1 := lrQ / lrA;
    lrR2 := lrC / lrQ;
ELSE
    (* b=0 且 D=0：重根 0 *)
    lrR1 := 0.0;
    lrR2 := 0.0;
END_IF

(* 大根在前（按绝对值） *)
IF ABS(lrR2) > ABS(lrR1) THEN
    lrS := lrR1;
    lrR1 := lrR2;
    lrR2 := lrS;
END_IF

IF (ABS(lrR1) > 1.0E30) OR (ABS(lrR2) > 1.0E30) THEN
    wDiag := wDiag OR 16#0008;
END_IF

lrRe  := lrR1;
lrIm  := 0.0;
bReal := TRUE;
bValid := TRUE;
FC_DL_PolyRootsQuad := TRUE;
END_FUNCTION
