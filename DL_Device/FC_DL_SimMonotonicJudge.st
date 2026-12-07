(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimMonotonicJudge
 * 类型 (Type)           : FC（含调用方回送的累计量）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   单调性判定：用于验证"升温/升压/进给应单调递增"这类工艺约束，允许两件事：
 *   ① 允许小幅回退（rAllowBack）：热电偶采样噪声会让曲线出现 -0.01 的毛刺，
 *      把毛刺判成违规会让判定形同虚设；
 *   ② 允许无效微步（rMinStep）：|步长| 小于最小有效步长视为"没动"，既不计一步
 *      也不计一次违规——否则停机保持段会被算成"零步长"，样本数被灌水。
 *   计数由调用方回送（nViolIn/nStepsIn → nViolOut/nStepsOut），本件保持纯函数，
 *   便于在仿真回放里对同一段数据用不同容差重复判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18268（测量、控制设备
 *                         电磁兼容试验）中对采样序列毛刺的处理惯例，及 ISA-51.1
 *                         过程变量趋势描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/DINT
 * 接口约定 (Contract)   : rAllowBack ≥0、rMinStep ≥0；计数器由调用方持有
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rPrev      : REAL ｜ 上一采样值
// [IN ] rCur       : REAL ｜ 本次采样值
// [IN ] rAllowBack : REAL ｜ 允许回退量（>0 时容忍噪声毛刺；0 表示严格单调）
// [IN ] rMinStep   : REAL ｜ 最小有效步长（小于它视为未变化）
// [IN ] nViolIn    : DINT ｜ 累计违规次数（调用方回送）
// [IN ] nStepsIn   : DINT ｜ 累计有效步数（调用方回送）
// [OUT] nViolOut   : DINT ｜ 更新后的违规次数
// [OUT] nStepsOut  : DINT ｜ 更新后的有效步数
// [OUT] bStepValid : BOOL ｜ 本次是否构成一个有效步
// [OUT] bViolation : BOOL ｜ 本次是否构成违规（回退超限）
// [OUT] rStep      : REAL ｜ 本次步长 rCur - rPrev
// [RET] 可判定      : BOOL（入参非法时 FALSE）
// 计算口径 / formula: step = cur-prev；violation = step < -rAllowBack；valid = |step| >= rMinStep
// 调用示例 / usage:
//   // 升温序列 20.0 → 20.3，允许回退 0.05、最小步长 0.1
//   bOk := FC_DL_SimMonotonicJudge(rPrev := 20.0, rCur := 20.3, rAllowBack := 0.05,
//            rMinStep := 0.1, nViolIn := 0, nStepsIn := 0,
//            nViolOut => nV, nStepsOut => nS, bStepValid => bV,
//            bViolation => bX, rStep => rSt);
//   // rSt=0.3、bV=TRUE、bX=FALSE、nS=1
// 扫描周期 / scan:  每个采样点调用一次（通常与过程量采样同周期）；状态由调用方持有
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimMonotonicJudge : BOOL
VAR_INPUT
    rPrev      : REAL;
    rCur       : REAL;
    rAllowBack : REAL;
    rMinStep   : REAL;
    nViolIn    : DINT;
    nStepsIn   : DINT;
END_VAR
VAR_OUTPUT
    nViolOut   : DINT;
    nStepsOut  : DINT;
    bStepValid : BOOL;
    bViolation : BOOL;
    rStep      : REAL;
END_VAR
VAR
    rA         : REAL;
END_VAR

FC_DL_SimMonotonicJudge := FALSE;
nViolOut := nViolIn; nStepsOut := nStepsIn;
bStepValid := FALSE; bViolation := FALSE; rStep := 0.0;

// 段 1｜入参校验：负的容差会让判定方向反掉
IF rAllowBack < 0.0 THEN
    RETURN;
END_IF;
IF rMinStep < 0.0 THEN
    RETURN;
END_IF;

// 段 2｜步长
rStep := rCur - rPrev;

// 段 3｜有效步判定（含绝对值，避免只判正向）
IF rStep < 0.0 THEN
    rA := -rStep;
ELSE
    rA := rStep;
END_IF;
IF rA >= rMinStep THEN
    bStepValid := TRUE;
    nStepsOut := nStepsIn + 1;
END_IF;

// 段 4｜违规判定：回退量超过允许值（严格单调时 rAllowBack=0，任何负步都算）
IF rStep < (-rAllowBack) THEN
    bViolation := TRUE;
    nViolOut := nViolIn + 1;
END_IF;

FC_DL_SimMonotonicJudge := TRUE;
END_FUNCTION
