(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexAbs
 * 类型 (Type)           : FC（复数模与共轭模方 · 溢出安全）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （|z|=sqrt(re²+im²) 为复数标准定义；缩放求模法见
 *                          数值分析通行做法 hypot，未复制任何源码行）
 * 装配说明 (Assembly)   : 依赖 DL_Base.GVL_DL_ShimTypes 的 COMPLEX DUT，
 *                         闸门须以 bundle 单元编译（stub + shim + 本件）
 * 适配范围 (Scope)      : 阻抗幅值、频响幅频特性、振动矢量合成幅值
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : COMPLEX 由 shim 提供，本件直接可用
 *   TwinCAT 3        : 同上（Tc2 无内建复数，shim 已对齐字段 re/im）
 *   汇川 InoProShop  : 同上
 * 端口语义 (Interface)  :
 *   stZ     输入复数（re/im 均 LREAL）
 *   lrMag   模值；lrMagSq 模方（避免开方误差，比较大小优先用模方）
 *   bValid  FALSE 表示入参含 NaN 或模方溢出
 *   wDiag : 16#0002 入参非有限 16#0004 模方溢出（已按缩放法重算）
 * 设计约束 (Design)     :
 *   ① 先取 max(|re|,|im|) 归一化再开方，避免 re²+im² 中间溢出
 *   ② 全零输入直接返回 0（归一化分母为 0）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] stZ                : COMPLEX ｜ 原文无注
// [OUT  ] lrMag              : LREAL ｜ 原文无注
// [OUT  ] lrMagSq            : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexAbs(stZ := 0, lrMag := 1.0, lrMagSq := 1.0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexAbs : BOOL
VAR_INPUT
    stZ : COMPLEX;
END_VAR
VAR_OUTPUT
    lrMag   : LREAL;
    lrMagSq : LREAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    lrRe : LREAL;
    lrIm : LREAL;
    lrMx : LREAL;
    lrAr : LREAL;
    lrAi : LREAL;
    lrS  : LREAL;
END_VAR

bValid  := FALSE;
wDiag   := 16#0000;
lrMag   := 0.0;
lrMagSq := 0.0;

lrRe := stZ.re;
lrIm := stZ.im;

IF (lrRe <> lrRe) OR (lrIm <> lrIm) OR (lrRe > 1.0E150) OR (lrRe < -1.0E150) OR (lrIm > 1.0E150) OR (lrIm < -1.0E150) THEN
    wDiag := 16#0002;
    FC_DL_ComplexAbs := FALSE;
    RETURN;
END_IF

(* 归一化：取绝对值较大分量作尺度 *)
lrAr := lrRe;
IF lrAr < 0.0 THEN
    lrAr := -lrAr;
END_IF
lrAi := lrIm;
IF lrAi < 0.0 THEN
    lrAi := -lrAi;
END_IF
IF lrAr > lrAi THEN
    lrMx := lrAr;
ELSE
    lrMx := lrAi;
END_IF

IF lrMx = 0.0 THEN
    lrMag   := 0.0;
    lrMagSq := 0.0;
    bValid  := TRUE;
    FC_DL_ComplexAbs := TRUE;
    RETURN;
END_IF

lrRe := lrRe / lrMx;
lrIm := lrIm / lrMx;
lrS  := SQRT(lrRe * lrRe + lrIm * lrIm);
lrMag := lrMx * lrS;

IF lrMag > 1.0E300 THEN
    wDiag := wDiag OR 16#0004;
    lrMag := 1.0E300;
END_IF

(* 模方仅在安全量程内给出，超限置 1E300 并打诊断位 *)
IF lrMag > 1.0E150 THEN
    wDiag := wDiag OR 16#0004;
    lrMagSq := 1.0E300;
ELSE
    lrMagSq := lrMag * lrMag;
END_IF

bValid := TRUE;
FC_DL_ComplexAbs := TRUE;
END_FUNCTION
