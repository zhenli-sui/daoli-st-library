(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OnOffController
 * 类型 (Type)           : FB（位式调节（滞环 + 最短通断时间））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：two-position control with hysteresis and minimum on/off time
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 压缩机/加热棒/泵的位式控制，保护执行机构不被频繁动作
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fPV/fSP 测量与给定；fHyst 滞环半宽；fTs 周期；fMinOnT/fMinOffT 最短通断 s；bEnable；bOut 输出；fOnTime/fOffTime 已持续时间；bValid；wDiag 16#0001
 * 设计约束 (Design)     : ① 先累计通断时间再判翻转，保证最短时间硬约束；② 滞环上下分开，中间区保持；③ 复位清计时并关断输出（安全侧）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fPV                : REAL ｜ 原文无注
// [IN   ] fSP                : REAL ｜ 原文无注
// [IN   ] fHyst              : REAL := 1.0 ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fMinOnT            : REAL := 0.0 ｜ 原文无注
// [IN   ] fMinOffT           : REAL := 0.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] bOut               : BOOL ｜ 原文无注
// [OUT  ] fOnTime            : REAL ｜ 原文无注
// [OUT  ] fOffTime           : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OnOffController(fPV := 1.0, fSP := 1.0, fHyst := 1.0, fTs := 1.0, fMinOnT := 1.0, fMinOffT := 1.0);
//   输出 bOut、fOnTime、fOffTime、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OnOffController
VAR_INPUT
    fPV      : REAL;
    fSP      : REAL;
    fHyst    : REAL := 1.0;
    fTs      : REAL := 0.1;
    fMinOnT  : REAL := 0.0;
    fMinOffT : REAL := 0.0;
    bEnable  : BOOL := TRUE;
    bReset   : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    bOut    : BOOL;
    fOnTime : REAL;
    fOffTime : REAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    bInit : BOOL;
END_VAR
wDiag := 0;
bValid := FALSE;
IF bReset OR (NOT bInit) THEN
    bOut := FALSE;
    fOnTime := 0.0;
    fOffTime := 0.0;
    bInit := TRUE;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0001;
ELSE
    IF bOut THEN
        fOnTime := fOnTime + fTs;
    ELSE
        fOffTime := fOffTime + fTs;
    END_IF
    IF NOT bEnable THEN
        IF bOut AND (fOnTime >= fMinOnT) THEN
            bOut := FALSE;
            fOnTime := 0.0;
            fOffTime := 0.0;
        END_IF
    ELSIF (NOT bOut) AND (fPV <= fSP - fHyst) AND (fOffTime >= fMinOffT) THEN
        bOut := TRUE;
        fOnTime := 0.0;
        fOffTime := 0.0;
    ELSIF bOut AND (fPV >= fSP + fHyst) AND (fOnTime >= fMinOnT) THEN
        bOut := FALSE;
        fOnTime := 0.0;
        fOffTime := 0.0;
    END_IF
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
