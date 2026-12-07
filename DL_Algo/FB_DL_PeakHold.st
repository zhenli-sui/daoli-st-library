(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PeakHold
 * 类型 (Type)           : FB（峰值/谷值保持，带线性衰减与复位）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （peak-hold / envelope follower 常规语义，仪表与
 *                          振动监测领域公开描述；未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅用 ABS/MIN/MAX 与实数运算
 * 适配范围 (Scope)      : 振动峰值捕捉、压力冲击记录、最大负载留痕、带宽余量评估
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn          实时值；bAbsMode 为真时取绝对值后再比较（双向振动峰值）
 *   fDecayPerS   峰值衰减速率（单位/秒），0 表示永久保持
 *   fTs          采样周期 s，<=0 时只保持不衰减（wDiag 16#0001）
 *   fPeak        峰值；fTrough 谷值（bAbsMode 下谷值恒 0，不参与判定）
 *   bReset       复位：峰值清零下界 / 谷值清零上界，bValid 置 FALSE
 *   bNewPeak     本周期刷新峰值（单周期脉冲）
 *   wDiag : 16#0001 Ts 非法 16#0003 输入非有限（保持原值）
 * 设计约束 (Design)    :
 *   ① 衰减只在「本周期无新峰值」时执行，避免衰减吞掉真实冲击
 *   ② 首扫以 fIn 播种，不从 0 起步（否则首个负峰会被误判为新谷）
 *   ③ 衰减步长按 fDecayPerS * fTs 线性推进，不做指数衰减以便现场标定
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL ｜ 原文无注
// [IN   ] fDecayPerS         : REAL := 0.0 ｜ 原文无注
// [IN   ] bAbsMode           : BOOL := FALSE ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fPeak              : REAL ｜ 原文无注
// [OUT  ] fTrough            : REAL ｜ 原文无注
// [OUT  ] bNewPeak           : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_PeakHold(fIn := 1.0, fTs := 1.0, fDecayPerS := 1.0, bAbsMode := TRUE, bReset := TRUE);
//   输出 fPeak、fTrough、bNewPeak、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PeakHold
VAR_INPUT
    fIn         : REAL;
    fTs         : REAL;
    fDecayPerS  : REAL := 0.0;
    bAbsMode    : BOOL := FALSE;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    fPeak    : REAL;
    fTrough  : REAL;
    bNewPeak : BOOL;
    bValid   : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    fV     : REAL;
    fStep  : REAL;
    bPrim  : BOOL;
    bBadIn : BOOL;
END_VAR

wDiag    := 16#0000;
bNewPeak := FALSE;

bBadIn := (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30);

IF bReset THEN
    bPrim := FALSE;
    bValid := FALSE;
    fPeak  := 0.0;
    fTrough := 0.0;
END_IF

IF (fTs <= 0.0) OR (fTs > 3600.0) THEN
    wDiag := wDiag OR 16#0001;
    fStep := 0.0;
ELSE
    fStep := ABS(fDecayPerS) * fTs;
END_IF

IF bBadIn THEN
    wDiag := wDiag OR 16#0003;
    RETURN;
END_IF

fV := fIn;
IF bAbsMode THEN
    fV := ABS(fIn);
END_IF

IF NOT bPrim THEN
    fPeak   := fV;
    fTrough := fV;
    bPrim   := TRUE;
    bValid  := TRUE;
    bNewPeak := TRUE;
    RETURN;
END_IF

(* 峰值通道 *)
IF fV > fPeak THEN
    fPeak    := fV;
    bNewPeak := TRUE;
ELSIF fStep > 0.0 THEN
    fPeak := fPeak - fStep;
    IF fPeak < 0.0 THEN
        fPeak := 0.0;
    END_IF
END_IF

(* 谷值通道：绝对值模式下不参与 *)
IF NOT bAbsMode THEN
    IF fV < fTrough THEN
        fTrough := fV;
    ELSIF fStep > 0.0 THEN
        fTrough := fTrough + fStep;
        IF fTrough > 0.0 THEN
            fTrough := 0.0;
        END_IF
    END_IF
ELSE
    fTrough := 0.0;
END_IF

bValid := TRUE;
END_FUNCTION_BLOCK
