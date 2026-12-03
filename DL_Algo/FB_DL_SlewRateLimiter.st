(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SlewRateLimiter
 * 类型 (Type)           : FB（斜率限幅器 · 上升/下降速率分别可设）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （rate limiter / slew rate limit 为运动控制与信号处理
 *                          通行做法：|Δy| ≤ rate·Ts，未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；需跨扫描保持 rLast，故为 FB 而非 FC
 * 适配范围 (Scope)      : 给定值斜坡（防执行机构冲击）、阀位速率限制、
 *                         传感器跳变平抑、加热功率爬升限制
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   rIn 输入；rMaxRise/rMaxFall 每秒最大上升/下降量（单位/秒，须 ≥0）
 *   fTs 采样周期 [s]，≤0 时用 0.001 兜底并置诊断位
 *   rOut 输出；bLimited 本扫描被限幅；bInit 首扫标志（首扫直通，不产生假斜坡）
 *   wDiag : 16#0001 Ts 非法（已兜底） 16#0002 速率参数为负（已取绝对值）
 *           16#0004 输入非有限（保持上次输出）
 * 设计约束 (Design)     :
 *   ① 首扫直通：避免上电后从 0 爬到设定值造成的启动延迟假象
 *   ② 速率参数为负时不静默：取绝对值并置位，提示组态错误
 *   ③ 非有限输入保持上次输出，绝不把 NaN 写入下游执行机构
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] rIn                : REAL ｜ 原文无注
// [IN   ] rMaxRise           : REAL ｜ 原文无注
// [IN   ] rMaxFall           : REAL ｜ 原文无注
// [IN   ] fTs                : REAL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] rOut               : REAL ｜ 原文无注
// [OUT  ] bLimited           : BOOL ｜ 原文无注
// [OUT  ] bInit              : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_SlewRateLimiter(rIn := 1.0, rMaxRise := 1.0, rMaxFall := 1.0, fTs := 1.0, bReset := TRUE);
//   输出 rOut、bLimited、bInit、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SlewRateLimiter
VAR_INPUT
    rIn      : REAL;
    rMaxRise : REAL;
    rMaxFall : REAL;
    fTs      : REAL;
    bReset   : BOOL;
END_VAR
VAR_OUTPUT
    rOut     : REAL;
    bLimited : BOOL;
    bInit    : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    lrUp   : LREAL;
    lrDn   : LREAL;
    lrTs   : LREAL;
    lrMax  : LREAL;
    lrD    : LREAL;
    lrPrev : LREAL;
    lrIn   : LREAL;
END_VAR

IF bReset THEN
    bInit := FALSE;
    rOut := 0.0;
    wDiag := 16#0000;
END_IF

lrTs := REAL_TO_LREAL(fTs);
IF lrTs <= 0.0 THEN
    lrTs := 0.001;
    wDiag := wDiag OR 16#0001;
END_IF

lrUp := REAL_TO_LREAL(rMaxRise);
IF lrUp < 0.0 THEN
    lrUp := -lrUp;
    wDiag := wDiag OR 16#0002;
END_IF
lrDn := REAL_TO_LREAL(rMaxFall);
IF lrDn < 0.0 THEN
    lrDn := -lrDn;
    wDiag := wDiag OR 16#0002;
END_IF

lrIn := REAL_TO_LREAL(rIn);
IF (lrIn <> lrIn) OR (lrIn > 1.0E30) OR (lrIn < -1.0E30) THEN
    wDiag := wDiag OR 16#0004;
    bLimited := FALSE;
    RETURN;
END_IF

IF NOT bInit THEN
    bInit := TRUE;
    rOut := rIn;
    bLimited := FALSE;
    RETURN;
END_IF

lrPrev := REAL_TO_LREAL(rOut);
lrD := lrIn - lrPrev;
bLimited := FALSE;

IF lrD > 0.0 THEN
    lrMax := lrUp * lrTs;
    IF lrD > lrMax THEN
        lrPrev := lrPrev + lrMax;
        bLimited := TRUE;
    ELSE
        lrPrev := lrIn;
    END_IF
ELSE
    lrMax := lrDn * lrTs;
    IF (-lrD) > lrMax THEN
        lrPrev := lrPrev - lrMax;
        bLimited := TRUE;
    ELSE
        lrPrev := lrIn;
    END_IF
END_IF

IF (lrPrev > 1.0E30) OR (lrPrev < -1.0E30) THEN
    IF lrPrev > 0.0 THEN
        lrPrev := 1.0E30;
    ELSE
        lrPrev := -1.0E30;
    END_IF
END_IF

rOut := LREAL_TO_REAL(lrPrev);
END_FUNCTION_BLOCK
