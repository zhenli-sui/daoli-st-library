(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SlewRate2nd
 * 类型 (Type)           : FB（二阶斜率限制（加速度 + 加加速度））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：jerk-limited motion profile（加速度限幅 + 加加速度限幅两段串联）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 伺服软启动、卷绕张力给定、阀位防冲击；比一阶限速更平滑（C1 连续加速度）
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fTgt 目标；fTs 周期；fVMax 速度限幅；fAmax 加速度限幅；fJmax 加加速度限幅；fKp/fKd 位置误差 PD 增益；fOut/fVel/fAcc 状态；bDone 到位
 * 设计约束 (Design)     : ① 先 PD 算加速度需求再按 fJmax*Ts 限变化率；② 速度/位置分别积分并限幅；③ 到位判据 |e|<=fTol 且 |v|<=fTol；④ 全部一阶积分，无平台专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fTgt               : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.01 ｜ 原文无注
// [IN   ] fVMax              : REAL := 100.0 ｜ 原文无注
// [IN   ] fAmax              : REAL := 1000.0 ｜ 原文无注
// [IN   ] fJmax              : REAL := 10000.0 ｜ 原文无注
// [IN   ] fKp                : REAL := 20.0 ｜ 原文无注
// [IN   ] fKd                : REAL := 1.0 ｜ 原文无注
// [IN   ] fTol               : REAL := 0.01 ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] fVel               : REAL ｜ 原文无注
// [OUT  ] fAcc               : REAL ｜ 原文无注
// [OUT  ] bDone              : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_SlewRate2nd(fTgt := 1.0, fTs := 1.0, fVMax := 1.0, fAmax := 1.0, fJmax := 1.0, fKp := 1.0);
//   输出 fOut、fVel、fAcc、bDone、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SlewRate2nd
VAR_INPUT
    fTgt   : REAL;
    fTs    : REAL := 0.01;
    fVMax  : REAL := 100.0;
    fAmax  : REAL := 1000.0;
    fJmax  : REAL := 10000.0;
    fKp    : REAL := 20.0;
    fKd    : REAL := 1.0;
    fTol   : REAL := 0.01;
    bReset : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    fVel   : REAL;
    fAcc   : REAL;
    bDone  : BOOL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    fErr    : REAL;
    fAccCmd : REAL;
    fDaMax  : REAL;
    bInit   : BOOL;
END_VAR
wDiag := 0;
bValid := FALSE;
IF bReset OR (NOT bInit) THEN
    fOut := fTgt;
    fVel := 0.0;
    fAcc := 0.0;
    bDone := TRUE;
    bInit := TRUE;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0001;
ELSE
    fErr := fTgt - fOut;
    fAccCmd := fKp * fErr - fKd * fVel;
    IF fAccCmd > fAmax THEN
        fAccCmd := fAmax;
    ELSIF fAccCmd < -fAmax THEN
        fAccCmd := -fAmax;
    END_IF
    fDaMax := fJmax * fTs;
    IF fAccCmd > fAcc + fDaMax THEN
        fAcc := fAcc + fDaMax;
    ELSIF fAccCmd < fAcc - fDaMax THEN
        fAcc := fAcc - fDaMax;
    ELSE
        fAcc := fAccCmd;
    END_IF
    fVel := fVel + fAcc * fTs;
    IF fVel > fVMax THEN
        fVel := fVMax;
    ELSIF fVel < -fVMax THEN
        fVel := -fVMax;
    END_IF
    fOut := fOut + fVel * fTs;
    bDone := (ABS(fErr) <= fTol) AND (ABS(fVel) <= fTol);
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
