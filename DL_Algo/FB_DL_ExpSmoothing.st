(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ExpSmoothing
 * 类型 (Type)           : FB（一阶指数平滑 / EMA，时常数口径）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Exponential smoothing / first-order IIR low-pass，
 *                           Robert Brown 1959 指数平滑定义；未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅用标准 IEC 实数运算与 EXP
 * 适配范围 (Scope)      : 传感器原始值去噪、设定值软启动、能耗/流量趋势平抑
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用      TwinCAT 3 : 直接可用
 *   汇川 InoProShop  : 直接可用      西门子 S7-1500 : 直接可用（无方言构造）
 * 端口语义 (Interface)  :
 *   fIn            原始采样值（非有限值被拒绝，保持上次输出）
 *   fTs            采样周期 s，<=0 视为参数错误（wDiag 16#0001，输出保持）
 *   fT             平滑时间常数 s，<=0 时退化为直通（wDiag 16#0002）
 *   fOut           平滑输出；bValid 为 FALSE 时不可用于联锁
 *   bReset         复位到 fInit 并重新进入首次扫描播种
 *   wDiag : 16#0001 Ts 非法 16#0002 T 非法 16#0003 输入非有限 16#0008 未初始化
 * 设计约束 (Design)    :
 *   ① 系数按 a = 1 - exp(-Ts/T) 精确离散化，避免 a = Ts/(T+Ts) 在大 Ts/T 下的偏差
 *   ② 首次扫描直接播种为 fIn（不做 0 起步爬升），bValid 置位前输出等于播种值
 *   ③ 内部 LREAL 累加、输出 REAL，长时间运行无累积舍入台阶
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL ｜ 原文无注
// [IN   ] fT                 : REAL ｜ 原文无注
// [IN   ] fInit              : REAL := 0.0 ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_ExpSmoothing(fIn := 1.0, fTs := 1.0, fT := 1.0, fInit := 1.0, bReset := TRUE);
//   输出 fOut、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ExpSmoothing
VAR_INPUT
    fIn    : REAL;
    fTs    : REAL;
    fT     : REAL;
    fInit  : REAL := 0.0;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    lrY     : LREAL;
    lrA     : LREAL;
    bPrimed : BOOL;
    bBadTs  : BOOL;
    bBadT   : BOOL;
    bBadIn  : BOOL;
END_VAR

wDiag := 16#0000;

IF bReset THEN
    bPrimed := FALSE;
    lrY     := REAL_TO_LREAL(fInit);
    bValid  := FALSE;
    wDiag   := wDiag OR 16#0008;
END_IF

bBadTs := (fTs <= 0.0) OR (fTs > 3600.0);
bBadT  := fT <= 0.0;
bBadIn := (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30);

IF bBadTs THEN
    wDiag := wDiag OR 16#0001;
END_IF
IF bBadT THEN
    wDiag := wDiag OR 16#0002;
END_IF
IF bBadIn THEN
    wDiag := wDiag OR 16#0003;
    fOut  := LREAL_TO_REAL(lrY);
    RETURN;
END_IF

IF NOT bPrimed THEN
    lrY     := REAL_TO_LREAL(fIn);
    bPrimed := TRUE;
    bValid  := TRUE;
    fOut    := fIn;
    RETURN;
END_IF

IF bBadTs THEN
    fOut := LREAL_TO_REAL(lrY);
    RETURN;
END_IF

IF bBadT THEN
    lrY := REAL_TO_LREAL(fIn);
    fOut := fIn;
    RETURN;
END_IF

(* a = 1 - exp(-Ts/T)；Ts/T 极小时用一阶展开保精度 *)
lrA := REAL_TO_LREAL(fTs) / REAL_TO_LREAL(fT);
IF lrA < 1.0E-4 THEN
    lrA := lrA - lrA * lrA * 0.5;
ELSE
    lrA := 1.0 - EXP(-lrA);
END_IF
IF lrA < 0.0 THEN
    lrA := 0.0;
ELSIF lrA > 1.0 THEN
    lrA := 1.0;
END_IF

lrY := lrY + lrA * (REAL_TO_LREAL(fIn) - lrY);

IF lrY > 1.0E30 THEN
    lrY := 1.0E30;
ELSIF lrY < -1.0E30 THEN
    lrY := -1.0E30;
END_IF

fOut   := LREAL_TO_REAL(lrY);
bValid := TRUE;
END_FUNCTION_BLOCK
