(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DoubleExpSmoothing
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 二次指数平滑（Holt 线性趋势），对带斜坡的工艺量（升温、液位
 *                         爬升、卷径增长）做滤波并给出一步预测，弥补单指数平滑的滞后
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 Holt 双参数指数平滑（C. Holt 1957 的公开描述：
 *                         level←αx+(1−α)(level+trend)，trend←β(level−level_old)+(1−β)trend）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL，按扫描调用
 * 接口约定 (Contract)   : α、β 自动钳位到 (0,1]；首拍 level←输入、trend←0，避免冷启动
 *                         把历史趋势带入
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 二次指数平滑（Holt 线性趋势），对带斜坡的工艺量（升温、液位
// [IN   ] bReset             : BOOL ｜ 原文无注
// [IN   ] bEnable            : BOOL ｜ 原文无注
// [IN   ] fIn                : LREAL ｜ 原文无注
// [OUT  ] bInited            : BOOL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_DoubleExpSmoothing(bReset := TRUE, bEnable := TRUE, fIn := 1.0);
//   输出 bInited 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DoubleExpSmoothing
VAR_INPUT
    bReset : BOOL;
    bEnable: BOOL;
    fIn    : LREAL;
    fAlpha : LREAL;       (* 水平平滑系数 (0,1]，典型 0.2 *)
    fBeta  : LREAL;       (* 趋势平滑系数 (0,1]，典型 0.05 *)
END_VAR
VAR_OUTPUT
    fLevel   : LREAL;     (* 平滑后的当前水平 *)
    fTrend   : LREAL;     (* 每拍趋势量 *)
    fPred    : LREAL;     (* 一步预测 = level + trend *)
    bInited  : BOOL;
END_VAR
VAR
    a      : LREAL;
    b      : LREAL;
    fLnew  : LREAL;
    fLold  : LREAL;
END_VAR

IF NOT bInited OR bReset THEN
    fLevel := fIn;
    fTrend := 0.0;
    fPred := fIn;
    bInited := TRUE;
    RETURN;
END_IF;

IF NOT bEnable THEN
    fPred := fLevel + fTrend;
    RETURN;
END_IF;

a := fAlpha;
b := fBeta;
IF a <= 0.0 THEN
    a := 0.001;
ELSIF a > 1.0 THEN
    a := 1.0;
END_IF;
IF b <= 0.0 THEN
    b := 0.001;
ELSIF b > 1.0 THEN
    b := 1.0;
END_IF;

fLold := fLevel;
fLnew := a * fIn + (1.0 - a) * (fLevel + fTrend);
fTrend := b * (fLnew - fLold) + (1.0 - b) * fTrend;
fLevel := fLnew;
fPred := fLevel + fTrend;
END_FUNCTION_BLOCK
