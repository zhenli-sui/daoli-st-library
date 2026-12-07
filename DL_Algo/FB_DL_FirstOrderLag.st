(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FirstOrderLag
 * 类型 (Type)           : FB（PT1 一阶惯性环节，零阶保持精确离散）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （first-order lag / PT1 element，阶跃响应 y=1-exp(-t/T)
 *                          的教科书定义；未复制任何源码行）
 * 适配范围 (Scope)      : 执行器/传感器滞后建模、设定值柔化、仿真对象模型
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn       输入；fT 时间常数 s（>0，<=0 退化为直通并置诊断）
 *   fTs       采样周期 s（<=0 参数错误，输出保持）
 *   fGain     静态增益（默认 1），负值允许（反向作用）
 *   bTrack    跟踪模式：输出直接等于 fIn * fGain 并同步内部状态（无扰投运）
 *   wDiag : 16#0001 Ts 非法 16#0002 T 非法 16#0003 输入非有限 16#0008 首扫播种
 * 设计约束 (Design)    :
 *   ① 用 y += (k*u - y)·(1-exp(-Ts/T))：Ts>>T 时系数自动趋 1，无 Ts/T 整数化误差，
 *      且恒稳定（系数必在 [0,1]）
 *   ② Ts/T 极小时取一阶展开 1-exp(-x) ≈ x - x^2/2，避免浮点相消丢精度
 *   ③ 首扫播种为 k*u，防止从 0 起步造成下游误判（如低限报警）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL ｜ 原文无注
// [IN   ] fT                 : REAL := 1.0 ｜ 原文无注
// [IN   ] fGain              : REAL := 1.0 ｜ 原文无注
// [IN   ] bTrack             : BOOL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_FirstOrderLag(fIn := 1.0, fTs := 1.0, fT := 1.0, fGain := 1.0, bTrack := TRUE, bReset := TRUE);
//   输出 fOut、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FirstOrderLag
VAR_INPUT
    fIn    : REAL;
    fTs    : REAL;
    fT     : REAL := 1.0;
    fGain  : REAL := 1.0;
    bTrack : BOOL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    lrY    : LREAL;
    lrK    : LREAL;
    lrTgt  : LREAL;
    lrA    : LREAL;
    lrX    : LREAL;
    bPrim  : BOOL;
END_VAR

wDiag := 16#0000;

IF bReset THEN
    bPrim := FALSE;
    bValid := FALSE;
    wDiag := wDiag OR 16#0008;
END_IF

IF (fTs <= 0.0) OR (fTs > 3600.0) THEN
    wDiag := wDiag OR 16#0001;
    fOut := LREAL_TO_REAL(lrY);
    RETURN;
END_IF

IF (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30) THEN
    wDiag := wDiag OR 16#0003;
    RETURN;
END_IF

lrK   := REAL_TO_LREAL(fGain);
lrTgt := REAL_TO_LREAL(fIn) * lrK;
IF lrTgt > 1.0E30 THEN
    lrTgt := 1.0E30;
ELSIF lrTgt < -1.0E30 THEN
    lrTgt := -1.0E30;
END_IF

IF bTrack OR NOT bPrim THEN
    lrY := lrTgt;
    bPrim := TRUE;
    bValid := TRUE;
    fOut := LREAL_TO_REAL(lrY);
    RETURN;
END_IF

IF fT <= 0.0 THEN
    wDiag := wDiag OR 16#0002;
    lrY := lrTgt;
    fOut := LREAL_TO_REAL(lrY);
    RETURN;
END_IF

lrX := REAL_TO_LREAL(fTs) / REAL_TO_LREAL(fT);
IF lrX < 1.0E-4 THEN
    lrA := lrX - lrX * lrX * 0.5;
ELSE
    lrA := 1.0 - EXP(-lrX);
END_IF
IF lrA < 0.0 THEN
    lrA := 0.0;
ELSIF lrA > 1.0 THEN
    lrA := 1.0;
END_IF

lrY := lrY + lrA * (lrTgt - lrY);
fOut := LREAL_TO_REAL(lrY);
bValid := TRUE;
END_FUNCTION_BLOCK
