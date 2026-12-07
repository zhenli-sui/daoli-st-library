(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsCorrelation
 * 类型 (Type)           : FC（Pearson 相关系数 + 简单线性回归系数）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Karl Pearson 积矩相关系数 r = Cxy/sqrt(Cxx·Cyy)，
 *                          最小二乘斜率/截距，统计学标准定义；未复制任何源码行）
 * 适配范围 (Scope)      : 双传感器一致性核查、变量线性相关性筛选、软测量特征选择
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afX/afY  成对样本（只读）；nCount 1..256
 *   lrR      Pearson r ∈ [-1,1]；lrSlope/lrIntercept 以 x 为自变量的回归系数
 *   bValid   nCount>=3 且两列方差均非零
 *   wDiag : 16#0001 样本数非法 16#0002 含非有限元（跳过该对）
 *           16#0004 某列方差为 0（相关系数无定义） 16#0008 有效对 <3
 * 设计约束 (Design)    :
 *   ① 先求两列均值再累加离差积与离差平方和（两遍法），比 (Σxy - ΣxΣy/n) 稳定
 *   ② 协方差分母统一用 (n-1) 抵消，r 中约掉，不受样本/总体口径影响
 *   ③ 任一方差为 0 时 r 无定义，返回 0 且 bValid=FALSE（不返回 1 的假强相关）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [INOUT] afX                : ARRAY[0..255] OF REAL ｜ 原文无注
// [INOUT] afY                : ARRAY[0..255] OF REAL ｜ 原文无注
// [OUT  ] lrR                : LREAL ｜ 原文无注
// [OUT  ] lrSlope            : LREAL ｜ 原文无注
// [OUT  ] lrIntercept        : LREAL ｜ 原文无注
// [OUT  ] nValid             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsCorrelation(nCount := 1, afX := aRef, afY := aRef, lrR := 1.0, lrSlope := 1.0, lrIntercept := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsCorrelation : BOOL
VAR_IN_OUT
    afX : ARRAY[0..255] OF REAL;
    afY : ARRAY[0..255] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
END_VAR
VAR_OUTPUT
    lrR         : LREAL;
    lrSlope     : LREAL;
    lrIntercept : LREAL;
    nValid      : INT;
    bValid      : BOOL;
    wDiag       : WORD;
END_VAR
VAR
    i     : INT;
    n     : LREAL;
    lrMx  : LREAL;
    lrMy  : LREAL;
    lrCxx : LREAL;
    lrCyy : LREAL;
    lrCxy : LREAL;
    lrDx  : LREAL;
    lrDy  : LREAL;
    fx    : REAL;
    fy    : REAL;
END_VAR

lrR         := 0.0;
lrSlope     := 0.0;
lrIntercept := 0.0;
nValid      := 0;
bValid      := FALSE;
wDiag       := 16#0000;

IF (nCount < 1) OR (nCount > 256) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_StatsCorrelation := FALSE;
    RETURN;
END_IF

(* 第一遍：均值 *)
n   := 0.0;
lrMx := 0.0;
lrMy := 0.0;
FOR i := 0 TO nCount - 1 DO
    fx := afX[i];
    fy := afY[i];
    IF (fx <> fx) OR (fy <> fy) OR (fx > 1.0E30) OR (fx < -1.0E30)
       OR (fy > 1.0E30) OR (fy < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
    ELSE
        n := n + 1.0;
        lrMx := lrMx + REAL_TO_LREAL(fx);
        lrMy := lrMy + REAL_TO_LREAL(fy);
    END_IF
END_FOR

nValid := LREAL_TO_INT(n);
IF nValid < 3 THEN
    wDiag := wDiag OR 16#0008;
    FC_DL_StatsCorrelation := FALSE;
    RETURN;
END_IF
lrMx := lrMx / n;
lrMy := lrMy / n;

(* 第二遍：离差积 *)
lrCxx := 0.0;
lrCyy := 0.0;
lrCxy := 0.0;
FOR i := 0 TO nCount - 1 DO
    fx := afX[i];
    fy := afY[i];
    IF NOT ((fx <> fx) OR (fy <> fy) OR (fx > 1.0E30) OR (fx < -1.0E30)
            OR (fy > 1.0E30) OR (fy < -1.0E30)) THEN
        lrDx := REAL_TO_LREAL(fx) - lrMx;
        lrDy := REAL_TO_LREAL(fy) - lrMy;
        lrCxx := lrCxx + lrDx * lrDx;
        lrCyy := lrCyy + lrDy * lrDy;
        lrCxy := lrCxy + lrDx * lrDy;
    END_IF
END_FOR

IF (lrCxx <= 0.0) OR (lrCyy <= 0.0) THEN
    wDiag := wDiag OR 16#0004;
    FC_DL_StatsCorrelation := FALSE;
    RETURN;
END_IF

lrR := lrCxy / SQRT(lrCxx * lrCyy);
IF lrR > 1.0 THEN
    lrR := 1.0;
ELSIF lrR < -1.0 THEN
    lrR := -1.0;
END_IF

lrSlope     := lrCxy / lrCxx;
lrIntercept := lrMy - lrSlope * lrMx;

bValid := TRUE;
FC_DL_StatsCorrelation := TRUE;
END_FUNCTION
