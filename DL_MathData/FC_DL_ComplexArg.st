(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexArg
 * 类型 (Type)           : FC（复数辐角 · 全象限 atan2）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （arg(z)=atan2(im,re)∈(-π,π]，复数标准定义）
 * 装配说明 (Assembly)   : 依赖 DL_Base.GVL_DL_ShimTypes 的 COMPLEX DUT，
 *                         bundle 编译单元（stub + shim + 本件）
 * 适配范围 (Scope)      : 阻抗相角、频响相频特性、矢量方位角、功率因数角
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : shim COMPLEX + 标准 ATAN2
 *   TwinCAT 3        : shim COMPLEX + 标准 ATAN2（弧度）
 *   汇川 InoProShop  : 同上
 * 端口语义 (Interface)  :
 *   stZ      输入复数
 *   lrArgRad 辐角（-π..π，rad）；lrArgDeg 同值转角度（-180..180）
 *   bValid   零复数无定义辐角 → FALSE（不返回随意的 0）
 *   wDiag : 16#0002 入参非有限 16#0010 零复数（辐角未定义）
 * 设计约束 (Design)     :
 *   ① 零复数（re=im=0）明确判无效，避免下游把 0 rad 当成真实相位
 *   ② 角度换算常数用 57.2957795130823（180/π），不引入 PI 符号依赖
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] stZ                : COMPLEX ｜ 原文无注
// [OUT  ] lrArgRad           : LREAL ｜ 原文无注
// [OUT  ] lrArgDeg           : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexArg(stZ := 0, lrArgRad := 1.0, lrArgDeg := 1.0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexArg : BOOL
VAR_INPUT
    stZ : COMPLEX;
END_VAR
VAR_OUTPUT
    lrArgRad : LREAL;
    lrArgDeg : LREAL;
    bValid   : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    lrRe  : LREAL;
    lrIm  : LREAL;
    lrRad : LREAL;
    lrAr  : LREAL;
    lrAi  : LREAL;
END_VAR

bValid   := FALSE;
wDiag    := 16#0000;
lrArgRad := 0.0;
lrArgDeg := 0.0;

lrRe := stZ.re;
lrIm := stZ.im;

IF (lrRe <> lrRe) OR (lrIm <> lrIm) OR (lrRe > 1.0E150) OR (lrRe < -1.0E150) OR (lrIm > 1.0E150) OR (lrIm < -1.0E150) THEN
    wDiag := 16#0002;
    FC_DL_ComplexArg := FALSE;
    RETURN;
END_IF

lrAr := lrRe;
IF lrAr < 0.0 THEN
    lrAr := -lrAr;
END_IF
lrAi := lrIm;
IF lrAi < 0.0 THEN
    lrAi := -lrAi;
END_IF

IF (lrAr = 0.0) AND (lrAi = 0.0) THEN
    wDiag := 16#0010;
    FC_DL_ComplexArg := FALSE;
    RETURN;
END_IF

lrRad := ATAN2(lrIm, lrRe);
lrArgRad := lrRad;
lrArgDeg := lrRad * 57.2957795130823;

bValid := TRUE;
FC_DL_ComplexArg := TRUE;
END_FUNCTION
