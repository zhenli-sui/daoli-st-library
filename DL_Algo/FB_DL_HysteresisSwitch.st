(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HysteresisSwitch
 * 类型 (Type)           : FB（双阈值滞环开关 · 施密特触发器式）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Schmitt trigger / two-threshold hysteresis，电子学与
 *                          控制工程标准描述，未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；需跨扫描保持 bOut，故为 FB
 * 适配范围 (Scope)      : 液位泵启停、压力高低限报警、温控器开关、
 *                         避免阈值附近抖动导致的执行机构频繁动作
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 直接可用
 * 端口语义 (Interface)  :
 *   rIn 测量值；rOn 上限（≥rOn 置位）；rOff 下限（≤rOff 复位）
 *   bInv TRUE 时逻辑取反（用于低限报警型）
 *   bOut 开关输出；bInit 首扫标志（首扫按当前值直接定态，无抖动）
 *   wDiag : 16#0001 rOn ≤ rOff（阈值倒错，自动交换并置位）
 *           16#0002 输入非有限（输出保持）
 * 设计约束 (Design)     :
 *   ① 阈值倒错不拒绝执行：自动交换并置诊断位，保证投产可用且可追溯
 *   ② 输入非有限时保持原态（不因 NaN 误停机，也不误启动）
 *   ③ 首扫按当前值定态，避免上电瞬间无谓动作
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] rIn                : REAL ｜ 原文无注
// [IN   ] rOn                : REAL ｜ 原文无注
// [IN   ] rOff               : REAL ｜ 原文无注
// [IN   ] bInv               : BOOL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] bOut               : BOOL ｜ 原文无注
// [OUT  ] bInit              : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_HysteresisSwitch(rIn := 1.0, rOn := 1.0, rOff := 1.0, bInv := TRUE, bReset := TRUE);
//   输出 bOut、bInit、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HysteresisSwitch
VAR_INPUT
    rIn   : REAL;
    rOn   : REAL;
    rOff  : REAL;
    bInv  : BOOL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    bOut  : BOOL;
    bInit : BOOL;
    wDiag : WORD;
END_VAR
VAR
    lrHi : LREAL;
    lrLo : LREAL;
    lrV  : LREAL;
    lrT  : LREAL;
    bRaw : BOOL;
END_VAR

IF bReset THEN
    bInit := FALSE;
    bOut := FALSE;
    wDiag := 16#0000;
END_IF

lrHi := REAL_TO_LREAL(rOn);
lrLo := REAL_TO_LREAL(rOff);

IF lrHi <= lrLo THEN
    lrT := lrHi;
    lrHi := lrLo;
    lrLo := lrT;
    wDiag := wDiag OR 16#0001;
END_IF

lrV := REAL_TO_LREAL(rIn);
IF (lrV <> lrV) OR (lrV > 1.0E30) OR (lrV < -1.0E30) THEN
    wDiag := wDiag OR 16#0002;
    RETURN;
END_IF

IF NOT bInit THEN
    bInit := TRUE;
    bRaw := (lrV >= lrHi);
    IF bInv THEN
        bOut := NOT bRaw;
    ELSE
        bOut := bRaw;
    END_IF
    RETURN;
END_IF

(* 滞环状态机：仅在越限时翻转，带内保持 *)
IF lrV >= lrHi THEN
    bRaw := TRUE;
ELSIF lrV <= lrLo THEN
    bRaw := FALSE;
ELSE
    bRaw := bOut;
    IF bInv THEN
        bRaw := NOT bRaw;
    END_IF
END_IF

IF bInv THEN
    bOut := NOT bRaw;
ELSE
    bOut := bRaw;
END_IF
END_FUNCTION_BLOCK
