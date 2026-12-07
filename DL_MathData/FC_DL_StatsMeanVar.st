(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsMeanVar
 * 类型 (Type)           : FC（均值/样本方差/标准差，Welford 单遍稳定算法）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （B. P. Welford 1962 单遍方差更新式，数值稳定标准算法；
 *                          未复制任何源码行）
 * 适配范围 (Scope)      : 质量特性过程能力初判、噪声水平评估、SPC 子组统计
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afV    样本数组（只读）；nCount 有效样本数 1..256
 *   bSample TRUE=样本方差（除 n-1），FALSE=总体方差（除 n）
 *   lrMean/lrVar/lrStd  均值、方差、标准差；lrMin/lrMax 极值
 *   bValid  nCount>=1 且样本有限
 *   wDiag : 16#0001 样本数非法 16#0002 含非有限元（已跳过并置位）
 *           16#0004 样本数 <2（方差无定义，返回 0）
 * 设计约束 (Design)    :
 *   ① Welford 递推：delta=x-mean; mean+=delta/n; M2+=delta*(x-mean)，
 *      避免 Σx²-（Σx)²/n 在大均值小方差时的相消失真
 *   ② 非有限样本跳过但不中断，跳过时诊断位置位，统计基于有效样本
 *   ③ n=1 时方差按 0 返回并置诊断，不返回 NaN 污染下游
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] bSample            : BOOL := TRUE ｜ 原文无注
// [INOUT] afV                : ARRAY[0..255] OF REAL ｜ 原文无注
// [OUT  ] lrMean             : LREAL ｜ 原文无注
// [OUT  ] lrVar              : LREAL ｜ 原文无注
// [OUT  ] lrStd              : LREAL ｜ 原文无注
// [OUT  ] lrMin              : LREAL ｜ 原文无注
// [OUT  ] lrMax              : LREAL ｜ 原文无注
// [OUT  ] nValid             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsMeanVar(nCount := 1, bSample := TRUE, afV := aRef, lrMean := 1.0, lrVar := 1.0, lrStd := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsMeanVar : BOOL
VAR_IN_OUT
    afV : ARRAY[0..255] OF REAL;
END_VAR
VAR_INPUT
    nCount  : INT;
    bSample : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    lrMean  : LREAL;
    lrVar   : LREAL;
    lrStd   : LREAL;
    lrMin   : LREAL;
    lrMax   : LREAL;
    nValid  : INT;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    i      : INT;
    n      : LREAL;
    lrMeanV: LREAL;
    lrM2   : LREAL;
    lrD    : LREAL;
    lrV    : LREAL;
    fV     : REAL;
    bSkip  : BOOL;
END_VAR

lrMean := 0.0;
lrVar  := 0.0;
lrStd  := 0.0;
lrMin  := 0.0;
lrMax  := 0.0;
nValid := 0;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 1) OR (nCount > 256) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_StatsMeanVar := FALSE;
    RETURN;
END_IF

n       := 0.0;
lrMeanV := 0.0;
lrM2    := 0.0;
bSkip   := FALSE;

FOR i := 0 TO nCount - 1 DO
    fV := afV[i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
    ELSE
        lrV := REAL_TO_LREAL(fV);
        n := n + 1.0;
        lrD := lrV - lrMeanV;
        lrMeanV := lrMeanV + lrD / n;
        lrM2 := lrM2 + lrD * (lrV - lrMeanV);
        IF n = 1.0 THEN
            lrMin := lrV;
            lrMax := lrV;
        ELSE
            IF lrV < lrMin THEN
                lrMin := lrV;
            END_IF
            IF lrV > lrMax THEN
                lrMax := lrV;
            END_IF
        END_IF
    END_IF
END_FOR

nValid := LREAL_TO_INT(n);
IF nValid < 1 THEN
    FC_DL_StatsMeanVar := FALSE;
    RETURN;
END_IF

lrMean := lrMeanV;

IF nValid < 2 THEN
    wDiag := wDiag OR 16#0004;
    lrVar := 0.0;
    lrStd := 0.0;
    bValid := TRUE;
    FC_DL_StatsMeanVar := TRUE;
    RETURN;
END_IF

IF lrM2 < 0.0 THEN
    lrM2 := 0.0;                       (* 数值噪声下 M2 可能微负 *)
END_IF

IF bSample THEN
    lrVar := lrM2 / (n - 1.0);
ELSE
    lrVar := lrM2 / n;
END_IF
lrStd  := SQRT(lrVar);
bValid := TRUE;
FC_DL_StatsMeanVar := TRUE;
END_FUNCTION
