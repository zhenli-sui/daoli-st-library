(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RatioControl
 * 类型 (Type)           : FB（比值控制（主从流量配比））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：ratio control with bias and output clamp（过程控制标准结构）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 燃烧空燃比、配液比例、添加剂投加；副流量给定 = 主流×比值 + 偏置
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fWild 主流测量；fRatio 比值；fBias 偏置；fMin/fMax 副回路给定限幅；bEnable；fSP 副回路给定；bLimited 被限幅；fRatioEff 生效比值；bValid；wDiag 16#0001 限幅反序
 * 设计约束 (Design)     : ① 限幅先于输出，偏置在乘法之后（工程惯例）；② 限幅反序自动交换并置诊断；③ fRatioEff 由实际输出反算，供监控判别是否被限
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fWild              : REAL ｜ 原文无注
// [IN   ] fRatio             : REAL := 1.0 ｜ 原文无注
// [IN   ] fBias              : REAL := 0.0 ｜ 原文无注
// [IN   ] fMin               : REAL := 0.0 ｜ 原文无注
// [IN   ] fMax               : REAL := 100.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [OUT  ] fSP                : REAL ｜ 原文无注
// [OUT  ] fRatioEff          : REAL ｜ 原文无注
// [OUT  ] bLimited           : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_RatioControl(fWild := 1.0, fRatio := 1.0, fBias := 1.0, fMin := 1.0, fMax := 1.0, bEnable := TRUE);
//   输出 fSP、fRatioEff、bLimited、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_RatioControl
VAR_INPUT
    fWild   : REAL;
    fRatio  : REAL := 1.0;
    fBias   : REAL := 0.0;
    fMin    : REAL := 0.0;
    fMax    : REAL := 100.0;
    bEnable : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    fSP       : REAL;
    fRatioEff : REAL;
    bLimited  : BOOL;
    bValid    : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    fRaw  : REAL;
    fLo   : REAL;
    fHi   : REAL;
END_VAR
wDiag := 0;
bValid := FALSE;
bLimited := FALSE;
fLo := fMin;
fHi := fMax;
IF fLo > fHi THEN
    fLo := fMax;
    fHi := fMin;
    wDiag := 16#0001;
END_IF
IF NOT bEnable THEN
    fSP := fLo;
    fRatioEff := 0.0;
    bValid := TRUE;
ELSE
    fRaw := fWild * fRatio + fBias;
    IF fRaw > fHi THEN
        fSP := fHi;
        bLimited := TRUE;
    ELSIF fRaw < fLo THEN
        fSP := fLo;
        bLimited := TRUE;
    ELSE
        fSP := fRaw;
    END_IF
    IF fWild <> 0.0 THEN
        fRatioEff := (fSP - fBias) / fWild;
    ELSE
        fRatioEff := fRatio;
    END_IF
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
