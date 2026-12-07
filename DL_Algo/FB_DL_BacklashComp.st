(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BacklashComp
 * 类型 (Type)           : FB（齿隙补偿（换向跳变））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：backlash compensation by direction reversal jump（机械传动常规补偿）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 齿轮/丝杠/连杆传动的换向空程补偿，提升定位精度
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fCmd 指令位置；fBacklash 总空程；fEps 方向判别死区；bReset；fOut 补偿后输出；nDir 当前方向（-1/0/1）；bJumped 本拍发生换向跳变；bValid
 * 设计约束 (Design)     : ① 换向瞬间按空程整体跳变一次，之后按增量跟随，累计不漂移；② 死区 fEps 抑制噪声导致的伪换向；③ 复位时输出对齐指令、方向清零
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fCmd               : REAL ｜ 原文无注
// [IN   ] fBacklash          : REAL := 0.0 ｜ 原文无注
// [IN   ] fEps               : REAL := 0.0001 ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] nDir               : INT ｜ 原文无注
// [OUT  ] bJumped            : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_BacklashComp(fCmd := 1.0, fBacklash := 1.0, fEps := 1.0, bReset := TRUE);
//   输出 fOut、nDir、bJumped、bValid 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BacklashComp
VAR_INPUT
    fCmd      : REAL;
    fBacklash : REAL := 0.0;
    fEps      : REAL := 0.0001;
    bReset    : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fOut     : REAL;
    nDir     : INT;
    bJumped  : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    fPrev : REAL;
    bInit : BOOL;
END_VAR
bJumped := FALSE;
bValid := TRUE;
IF bReset OR (NOT bInit) THEN
    fPrev := fCmd;
    fOut := fCmd;
    nDir := 0;
    bInit := TRUE;
ELSE
    IF fCmd > fPrev + fEps THEN
        IF nDir = -1 THEN
            fOut := fOut + fBacklash;
            bJumped := TRUE;
        END_IF
        nDir := 1;
    ELSIF fCmd < fPrev - fEps THEN
        IF nDir = 1 THEN
            fOut := fOut - fBacklash;
            bJumped := TRUE;
        END_IF
        nDir := -1;
    END_IF
    fOut := fOut + (fCmd - fPrev);
    fPrev := fCmd;
END_IF
END_FUNCTION_BLOCK
