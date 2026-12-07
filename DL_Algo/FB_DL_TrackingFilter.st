(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrackingFilter
 * 类型 (Type)           : FB（给定跟踪滤波（斜坡 + 一阶滞后））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：setpoint tracking: rate limiter cascaded with first-order lag
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 主汽温/张力等大惯性回路给定平滑，减少阀门磨损与超调
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fSP 原始给定；fTs 周期 s；fRate 最大变化率 单位/s；fTau 滞后时间 s；bReset；fRamp 斜坡后给定；fOut 滤波输出；bLimited 处于限速；bValid
 * 设计约束 (Design)     : ① 斜坡段按 fRate*fTs 步进；② 一阶 alpha=Ts/(Ts+fTau)，fTau≤0 退化为直通；③ 复位时斜坡与输出同时对齐 fSP，避免上电爬坡
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fSP                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fRate              : REAL := 10.0 ｜ 原文无注
// [IN   ] fTau               : REAL := 1.0 ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fRamp              : REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bLimited           : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_TrackingFilter(fSP := 1.0, fTs := 1.0, fRate := 1.0, fTau := 1.0, bReset := TRUE);
//   输出 fRamp、fOut、bLimited、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TrackingFilter
VAR_INPUT
    fSP    : REAL;
    fTs    : REAL := 0.1;
    fRate  : REAL := 10.0;
    fTau   : REAL := 1.0;
    bReset : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fRamp    : REAL;
    fOut     : REAL;
    bLimited : BOOL;
    bValid   : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    fStep  : REAL;
    fDelta : REAL;
    fAlpha : REAL;
    bInit  : BOOL;
END_VAR
wDiag := 0;
bValid := FALSE;
IF bReset OR (NOT bInit) THEN
    fRamp := fSP;
    fOut := fSP;
    bLimited := FALSE;
    bInit := TRUE;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0001;
ELSE
    fStep := fRate * fTs;
    fDelta := fSP - fRamp;
    bLimited := FALSE;
    IF fDelta > fStep THEN
        fRamp := fRamp + fStep;
        bLimited := TRUE;
    ELSIF fDelta < -fStep THEN
        fRamp := fRamp - fStep;
        bLimited := TRUE;
    ELSE
        fRamp := fSP;
    END_IF
    IF fTau > 0.0 THEN
        fAlpha := fTs / (fTs + fTau);
        fOut := fOut + fAlpha * (fRamp - fOut);
    ELSE
        fOut := fRamp;
    END_IF
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
