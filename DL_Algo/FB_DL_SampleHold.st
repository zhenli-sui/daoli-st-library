(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SampleHold
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 采样保持（触发沿锁存瞬时值）：称重稳定点取值、飞剪定长标记、
 *                         视觉拍照时坐标冻结
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开功能定义 sample-and-hold（采样定理配套的零阶保持器 ZOH）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 手工边沿检测，不依赖 R_TRIG 实例
 * 接口约定 (Contract)   : 上升沿锁存 fIn；bHeld 表示已持有有效值；bReset 清保持值并
 *                         置 bHeld=FALSE（下游须据此判无效，不可当 0 用）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 采样保持（触发沿锁存瞬时值）：称重稳定点取值、飞剪定长标记、
// [IN   ] bReset             : BOOL ｜ 原文无注
// [IN   ] fIn                : LREAL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_SampleHold(bReset := TRUE, fIn := 1.0);
//   输出 bReset、fIn 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SampleHold
VAR_INPUT
    bTrig  : BOOL;          (* 采样触发（上升沿有效） *)
    bReset : BOOL;
    fIn    : LREAL;
END_VAR
VAR_OUTPUT
    fHeld  : LREAL;         (* 保持值 *)
    bHeld  : BOOL;          (* 已采到有效样本 *)
    nCount : INT;           (* 累计采样次数（诊断，INT 满即回绕） *)
END_VAR
VAR
    bPrev : BOOL;
END_VAR

IF bReset THEN
    fHeld := 0.0;
    bHeld := FALSE;
    nCount := 0;
    bPrev := bTrig;
    RETURN;
END_IF;

IF bTrig AND NOT bPrev THEN
    fHeld := fIn;
    bHeld := TRUE;
    nCount := nCount + 1;
END_IF;

bPrev := bTrig;
END_FUNCTION_BLOCK
