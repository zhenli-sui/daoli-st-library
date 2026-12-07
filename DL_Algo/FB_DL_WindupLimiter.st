(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WindupLimiter
 * 类型 (Type)           : FB（积分抗饱和限幅器）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：integrator anti-windup by conditional clamping（Åström 条件积分/钳位法）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : PID 积分项独立封装，串级副回路或手自动切换时防积分饱和
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fErr 偏差；fTs 周期；fKi 积分增益 1/s；fOutMin/fOutMax 限幅；bHold 冻结积分；bReset 清零；fIntegral 积分状态；fOut 限幅后输出；bSat 饱和标志；bValid；wDiag 16#0001
 * 设计约束 (Design)     : ① 饱和时把状态直接钳到限值（非回算），实现简单且无参数；② bHold 优先于积分累加，供手自动无扰切换；③ 限幅反序自动交换
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fErr               : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fKi                : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutMin            : REAL := -100.0 ｜ 原文无注
// [IN   ] fOutMax            : REAL := 100.0 ｜ 原文无注
// [IN   ] bHold              : BOOL := FALSE ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fIntegral          : REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bSat               : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_WindupLimiter(fErr := 1.0, fTs := 1.0, fKi := 1.0, fOutMin := 1.0, fOutMax := 1.0, bHold := TRUE);
//   输出 fIntegral、fOut、bSat、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WindupLimiter
VAR_INPUT
    fErr    : REAL;
    fTs     : REAL := 0.1;
    fKi     : REAL := 0.0;
    fOutMin : REAL := -100.0;
    fOutMax : REAL := 100.0;
    bHold   : BOOL := FALSE;
    bReset  : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fIntegral : REAL;
    fOut      : REAL;
    bSat      : BOOL;
    bValid    : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    fLo : REAL;
    fHi : REAL;
END_VAR
wDiag := 0;
bValid := FALSE;
bSat := FALSE;
fLo := fOutMin;
fHi := fOutMax;
IF fLo > fHi THEN
    fLo := fOutMax;
    fHi := fOutMin;
    wDiag := 16#0001;
END_IF
IF bReset THEN
    fIntegral := 0.0;
    fOut := 0.0;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0002;
    fOut := fIntegral;
ELSE
    IF NOT bHold THEN
        fIntegral := fIntegral + fKi * fErr * fTs;
    END_IF
    IF fIntegral > fHi THEN
        fIntegral := fHi;
        fOut := fHi;
        bSat := TRUE;
    ELSIF fIntegral < fLo THEN
        fIntegral := fLo;
        fOut := fLo;
        bSat := TRUE;
    ELSE
        fOut := fIntegral;
    END_IF
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
