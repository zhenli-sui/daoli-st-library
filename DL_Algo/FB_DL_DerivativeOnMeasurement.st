(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DerivativeOnMeasurement
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 测量微分（对测量值而非偏差求导）+ 一阶滤波，用于消除设定值
 *                         阶跃时的“微分冲击”，并与存量 PID 的微分口径对齐
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开控制实践 derivative-on-measurement 与 derivative filter
 *                         （工业 PID 标准变体，见 ISA 标准 PID 形式的公开描述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL + fTsS
 * 接口约定 (Contract)   : fTauS<=0 时只用未滤波微分；首拍不输出微分（避免冷启动冲击）；
 *                         滤波系数 α=Ts/(Tau+Ts)，Tau 越大越平滑
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 测量微分（对测量值而非偏差求导）+ 一阶滤波，用于消除设定值
// [IN   ] bReset             : BOOL ｜ 原文无注
// [IN   ] bEnable            : BOOL ｜ 原文无注
// [IN   ] fTsS               : LREAL ｜ 原文无注
// [OUT  ] bInited            : BOOL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_DerivativeOnMeasurement(bReset := TRUE, bEnable := TRUE, fTsS := 1.0);
//   输出 bInited 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DerivativeOnMeasurement
VAR_INPUT
    bReset : BOOL;
    bEnable: BOOL;
    fMeas  : LREAL;         (* 测量值 *)
    fTauS  : LREAL;         (* 微分滤波时间常数 [s]，典型 0.05 *)
    fTsS   : LREAL;
END_VAR
VAR_OUTPUT
    fDiff  : LREAL;         (* 微分项（已滤波）[单位/s] *)
    fRaw   : LREAL;         (* 未滤波微分（诊断） *)
    bInited: BOOL;
END_VAR
VAR
    fPrev : LREAL;
    fTs   : LREAL;
    fAl   : LREAL;
END_VAR

IF bReset THEN
    fPrev := fMeas;
    fDiff := 0.0;
    fRaw := 0.0;
    bInited := FALSE;
    RETURN;
END_IF;

IF NOT bInited THEN
    fPrev := fMeas;
    bInited := TRUE;
    fDiff := 0.0;
    fRaw := 0.0;
    RETURN;
END_IF;

IF NOT bEnable THEN
    fPrev := fMeas;          (* 停用期间跟踪测量，避免恢复瞬间产生大微分 *)
    fDiff := 0.0;
    fRaw := 0.0;
    RETURN;
END_IF;

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;
END_IF;

fRaw := (fMeas - fPrev) / fTs;
fPrev := fMeas;

IF fTauS > 0.0 THEN
    fAl := fTs / (fTauS + fTs);
    fDiff := fDiff + fAl * (fRaw - fDiff);
ELSE
    fDiff := fRaw;
END_IF;
END_FUNCTION_BLOCK
