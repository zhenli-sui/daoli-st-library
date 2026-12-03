(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OverrideSelect
 * 类型 (Type)           : FB（超驰/低高选（带强制覆盖））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：override selector (low/high select with manual override)
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 压缩机防喘振、炉膛负压保护：正常回路与保护回路取低/高值，保护可强制接管
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fA/fB 两路候选；nMode 0=低选 1=高选；bOverride 强制接管；fOvVal 强制值；fOut 输出；nActive 生效通道（0=A 1=B 2=强制）；bOverridden；bValid；wDiag 16#0001 模式非法
 * 设计约束 (Design)     : ① 低选保险方向默认（安全侧）；② 强制接管优先于选择，nActive=2 可追溯；③ 两路相等时取 A，避免通道抖动
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fA                 : REAL ｜ 原文无注
// [IN   ] fB                 : REAL ｜ 原文无注
// [IN   ] nMode              : INT := 0 ｜ 原文无注
// [IN   ] bOverride          : BOOL := FALSE ｜ 原文无注
// [IN   ] fOvVal             : REAL := 0.0 ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] nActive            : INT ｜ 原文无注
// [OUT  ] bOverridden        : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_OverrideSelect(fA := 1.0, fB := 1.0, nMode := 1, bOverride := TRUE, fOvVal := 1.0);
//   输出 fOut、nActive、bOverridden、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OverrideSelect
VAR_INPUT
    fA        : REAL;
    fB        : REAL;
    nMode     : INT := 0;
    bOverride : BOOL := FALSE;
    fOvVal    : REAL := 0.0;
END_VAR
VAR_OUTPUT
    fOut        : REAL;
    nActive     : INT;
    bOverridden : BOOL;
    bValid      : BOOL;
    wDiag       : WORD;
END_VAR
wDiag := 0;
bValid := FALSE;
bOverridden := FALSE;
nActive := 0;
IF (nMode <> 0) AND (nMode <> 1) THEN
    wDiag := 16#0001;
    fOut := fA;
ELSIF bOverride THEN
    fOut := fOvVal;
    nActive := 2;
    bOverridden := TRUE;
    bValid := TRUE;
ELSIF nMode = 0 THEN
    IF fB < fA THEN
        fOut := fB;
        nActive := 1;
    ELSE
        fOut := fA;
        nActive := 0;
    END_IF
    bValid := TRUE;
ELSE
    IF fB > fA THEN
        fOut := fB;
        nActive := 1;
    ELSE
        fOut := fA;
        nActive := 0;
    END_IF
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
