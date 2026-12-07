(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimActuatorBacklash
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·执行器非理想性
 * 功能 (Function)       :
 *   模拟阀门/执行器的机械回差（backlash）：指令换向时，必须先走完一段"空行程"
 *   才开始真正动作。回差是振荡与定位偏差的常见根因，但在理想仿真里完全不存在，
 *   导致"仿真调好的 PID 上现场就抖"。
 *   模型：维护"有效间隙"fGap，换向时 fGap 重置为 fBacklash；每周期移动量先扣间隙，
 *   扣完的部分才转化为位移。速率限制与死区同时生效，顺序必须是
 *   "先扣间隙 → 再限速 → 再叠死区"，顺序颠倒会让回差被限速掩盖（回差看起来变小）。
 *   为什么回差与死区要分开建模：死区是"指令不变时输出也不动"的容差，
 *   回差是"指令反向时必须先补的空行程"——两者对闭环的影响完全不同：
 *   死区造成稳态误差，回差造成极限环振荡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据调节阀机械回差特性
 *                         （IEC 60534-1 定位精度）与摩擦/间隙建模惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；输出为 0..100 行程百分比
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] fCmd       : REAL ｜ 指令行程 %（0..100）
// [IN ] fBacklash  : REAL ｜ 回差 %（0..10，典型 0.5~2.0）
// [IN ] fDeadband  : REAL ｜ 死区 %（0..5，典型 0.2~1.0）
// [IN ] fRatePctS  : REAL ｜ 最大速度 %/s（0=不限速）
// [IN ] fDtMs      : REAL ｜ 调用间隔 ms
// [OUT] fOut       : REAL ｜ 实际行程 %
// [OUT] bReversed  : BOOL｜ 本周期发生换向（间隙被重置）
// [OUT] fGapLeft   : REAL ｜ 剩余空行程 %
// [OUT] fErr       : REAL ｜ 指令−实际（含回差与死区贡献）
// [OUT] bInDeadband : BOOL｜ 指令落在死区内（不动作）
// 计算口径 / formula: 有效位移 = max(0, |Δcmd| − fGapLeft)，fGapLeft 递减
// 调用示例 / usage:
//   fbV(bEnable := TRUE, fCmd := fSp, fBacklash := 1.5, fDeadband := 0.5,
//       fRatePctS := 25.0, fDtMs := 100.0, fOut => fPos, bReversed => bRv,
//       fGapLeft => fGl, fErr => fE, bInDeadband => bDb);
//   // 100 ms 周期、25%/s → 每周期最多 2.5%，回差 1.5% 会在换向时先"空转"一周期
// 扫描周期 / scan:  与任务同周期；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimActuatorBacklash
VAR_INPUT
    bEnable   : BOOL;
    fCmd      : REAL;
    fBacklash : REAL;
    fDeadband : REAL;
    fRatePctS : REAL;
    fDtMs     : REAL;
END_VAR
VAR_OUTPUT
    fOut      : REAL;
    bReversed : BOOL;
    fGapLeft  : REAL;
    fErr      : REAL;
    bInDeadband : BOOL;
END_VAR
VAR
    fGap      : REAL;
    fPrevCmd  : REAL;
    fStep     : REAL;
    fMaxStep  : REAL;
    fDelta    : REAL;
    fSign     : REAL;
    bInit     : BOOL;
    bDirUp    : BOOL;
    bPrevDirUp : BOOL;
END_VAR

IF NOT bInit THEN
    fOut := fCmd;
    fPrevCmd := fCmd;
    fGap := 0.0;
    bDirUp := TRUE;
    bPrevDirUp := TRUE;
    bInit := TRUE;
END_IF;

bReversed := FALSE;
bInDeadband := FALSE;

// 段 1｜直通
IF NOT bEnable THEN
    fOut := fCmd;
    fGap := 0.0;
    fGapLeft := 0.0;
    fErr := 0.0;
    fPrevCmd := fCmd;
    RETURN;
END_IF;

// 段 2｜指令差与死区：|Δ| ≤ 死区时完全不动作（含回差补偿）
fDelta := fCmd - fOut;
bInDeadband := (fDelta <= fDeadband) AND (fDelta >= (0.0 - fDeadband));
IF bInDeadband THEN
    fGapLeft := fGap;
    fErr := fDelta;
    fPrevCmd := fCmd;
    RETURN;
END_IF;

// 段 3｜换向判定与间隙重置：方向由指令差决定，不由指令绝对值决定
bDirUp := (fDelta > 0.0);
IF bDirUp <> bPrevDirUp THEN
    fGap := fBacklash;
    bReversed := TRUE;
END_IF;
bPrevDirUp := bDirUp;

// 段 4｜空行程扣减：先补间隙，剩余才成位移
fStep := fDelta;
IF fStep < 0.0 THEN
    fStep := 0.0 - fStep;
    fSign := -1.0;
ELSE
    fSign := 1.0;
END_IF;

IF fGap > 0.0 THEN
    IF fStep <= fGap THEN
        fGap := fGap - fStep;
        fStep := 0.0;
    ELSE
        fStep := fStep - fGap;
        fGap := 0.0;
    END_IF;
END_IF;

// 段 5｜限速：限的是"扣除间隙后的有效位移"，不是原始指令差
IF fRatePctS > 0.0 THEN
    fMaxStep := fRatePctS * (fDtMs / 1000.0);
    IF fStep > fMaxStep THEN
        fStep := fMaxStep;
    END_IF;
END_IF;

fOut := fOut + fSign * fStep;
IF fOut < 0.0 THEN
    fOut := 0.0;
END_IF;
IF fOut > 100.0 THEN
    fOut := 100.0;
END_IF;

fGapLeft := fGap;
fErr := fCmd - fOut;
fPrevCmd := fCmd;
END_FUNCTION_BLOCK
