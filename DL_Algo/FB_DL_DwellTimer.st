(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DwellTimer
 * 类型 (Type)           : FB（驻留计时器（最短运行/停歇））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：dwell / minimum run-time timer with command buffering
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 电机星三角切换间隔、阀切换驻留、设备启停最小间隔保护
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : bCmd 请求；fTs 周期；fMinOn/fMinOff 最短通/断时间 s；bOut 实际输出；fDwell 当前驻留已计时间；bHolding 处于强制驻留；bValid；wDiag 16#0001
 * 设计约束 (Design)     : ① 请求到来后若无冲突立即响应；② 冲突时保持原态并累计驻留时间，到时自动跟随请求；③ 计时按 fTs 累加，不依赖平台定时器
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] bCmd               : BOOL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fMinOn             : REAL := 0.0 ｜ 原文无注
// [IN   ] fMinOff            : REAL := 0.0 ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] bOut               : BOOL ｜ 原文无注
// [OUT  ] fDwell             : REAL ｜ 原文无注
// [OUT  ] bHolding           : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_DwellTimer(bCmd := TRUE, fTs := 1.0, fMinOn := 1.0, fMinOff := 1.0, bReset := TRUE);
//   输出 bOut、fDwell、bHolding、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DwellTimer
VAR_INPUT
    bCmd    : BOOL;
    fTs     : REAL := 0.1;
    fMinOn  : REAL := 0.0;
    fMinOff : REAL := 0.0;
    bReset  : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    bOut     : BOOL;
    fDwell   : REAL;
    bHolding : BOOL;
    bValid   : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    bInit : BOOL;
END_VAR
wDiag := 0;
bValid := FALSE;
IF bReset OR (NOT bInit) THEN
    bOut := FALSE;
    fDwell := 0.0;
    bHolding := FALSE;
    bInit := TRUE;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0001;
ELSE
    bHolding := FALSE;
    IF bCmd <> bOut THEN
        IF bOut THEN
            IF fDwell >= fMinOn THEN
                bOut := FALSE;
                fDwell := 0.0;
            ELSE
                bHolding := TRUE;
            END_IF
        ELSE
            IF fDwell >= fMinOff THEN
                bOut := TRUE;
                fDwell := 0.0;
            ELSE
                bHolding := TRUE;
            END_IF
        END_IF
    END_IF
    fDwell := fDwell + fTs;
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
