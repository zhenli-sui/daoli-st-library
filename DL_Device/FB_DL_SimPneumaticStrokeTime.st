(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPneumaticStrokeTime
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·执行器非理想性
 * 功能 (Function)       :
 *   模拟气动执行器行程时间随气源压力变化：气压不足时行程变慢、末端爬行。
 *   依据：气动薄膜/活塞执行器的行程速度近似与气源压力成正比（充气流量 ∝ 压差），
 *   故时间 = 额定时间 × (额定压力 / 实际压力)。这个关系在 4~6 bar 区间误差约 10%，
 *   用于"气源掉压 → 阀门跟不上 → 联锁动作滞后"的因果验证已足够。
 *   为什么值得单独一件：气源压力是全场共用变量，单台设备的联锁整定值往往按
 *   额定 6 bar 算。一旦空压机切换、储气罐压降到 4.5 bar，所有阀慢 33%，
 *   事故复盘时"阀门动作超时"报警会同时出现在十几台设备上——如果仿真里没有
 *   这一层，永远复现不出这类"共因失效"。
 *   末端爬行：行程剩余 < 5% 时速率再降 40%，模拟密封摩擦力在低压下占主导。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据气动执行器行程特性
 *                         （充气流量与压差关系）及 IEC 61511 共因失效分析要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；行程 0..100%，正向/反向时间可分别标定
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable     : BOOL｜ FALSE 时直通
// [IN ] fCmd        : REAL ｜ 目标行程 %（0..100）
// [IN ] fSupplyBar  : REAL ｜ 实际气源压力 bar（2.0..10.0）
// [IN ] fRefBar     : REAL ｜ 额定气源压力 bar（通常 6.0）
// [IN ] fOpenSecRef : REAL ｜ 额定压力下全行程开时间 s（典型 2..30）
// [IN ] fCloseSecRef: REAL ｜ 额定压力下全行程关时间 s
// [IN ] fDtMs       : REAL ｜ 调用间隔 ms
// [OUT] fOut        : REAL ｜ 实际行程 %
// [OUT] bMoving     : BOOL｜ 正在动作
// [OUT] fTimeEstSec : REAL ｜ 当前压力下走完全行程的估计时间 s
// [OUT] bSupplyLow  : BOOL｜ 气源低于额定 80%
// [OUT] bCreep      : BOOL｜ 处于末端爬行区
// 计算口径 / formula: T = Tref × (fRefBar/fSupplyBar)；速率 = 100/T（%/s）；
//                     末端 5% 区速率再 ×0.6
// 调用示例 / usage:
//   fbP(bEnable := TRUE, fCmd := fSp, fSupplyBar := 4.5, fRefBar := 6.0,
//       fOpenSecRef := 8.0, fCloseSecRef := 6.0, fDtMs := 100.0,
//       fOut => fPos, bMoving => bMv, fTimeEstSec => fTe, bSupplyLow => bLw, bCreep => bCr);
//   // 4.5 bar → 开时间 8×6/4.5 ≈ 10.7 s，比额定慢 33%
// 扫描周期 / scan:  与任务同周期；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPneumaticStrokeTime
VAR_INPUT
    bEnable      : BOOL;
    fCmd         : REAL;
    fSupplyBar   : REAL;
    fRefBar      : REAL;
    fOpenSecRef  : REAL;
    fCloseSecRef : REAL;
    fDtMs        : REAL;
END_VAR
VAR_OUTPUT
    fOut        : REAL;
    bMoving     : BOOL;
    fTimeEstSec : REAL;
    bSupplyLow  : BOOL;
    bCreep      : BOOL;
END_VAR
VAR
    fT      : REAL;
    fRate   : REAL;
    fStep   : REAL;
    fDelta  : REAL;
    fPress  : REAL;
    bInit   : BOOL;
END_VAR

IF NOT bInit THEN
    fOut := fCmd;
    bInit := TRUE;
END_IF;

bMoving := FALSE;
bCreep := FALSE;
bSupplyLow := FALSE;

// 段 1｜直通
IF NOT bEnable THEN
    fOut := fCmd;
    fTimeEstSec := 0.0;
    RETURN;
END_IF;

// 段 2｜压力有效域：低于 2 bar 视为气源失效，按 2 bar 算（不能除零）
fPress := fSupplyBar;
IF fPress < 2.0 THEN
    fPress := 2.0;
END_IF;
IF fPress > 10.0 THEN
    fPress := 10.0;
END_IF;
IF fRefBar <= 0.0 THEN
    fRefBar := 6.0;
END_IF;

bSupplyLow := (fSupplyBar < (fRefBar * 0.8));

// 段 3｜方向选额定时间，按压力折算
fDelta := fCmd - fOut;
IF fDelta >= 0.0 THEN
    fT := fOpenSecRef;
ELSE
    fT := fCloseSecRef;
END_IF;
IF fT <= 0.1 THEN
    fT := 0.1;                         // 除零防线：额定时间不可能为 0
END_IF;
fTimeEstSec := fT * (fRefBar / fPress);
IF fTimeEstSec <= 0.01 THEN
    fTimeEstSec := 0.01;
END_IF;

// 段 4｜速率与末端爬行
fRate := 100.0 / fTimeEstSec;          // %/s
bCreep := (fDelta >= 0.0) AND (fDelta < 5.0) OR (fDelta < 0.0) AND (fDelta > -5.0);
IF bCreep THEN
    fRate := fRate * 0.6;
END_IF;

fStep := fRate * (fDtMs / 1000.0);
IF fDelta > 0.0 THEN
    IF fStep > fDelta THEN
        fStep := fDelta;
    END_IF;
    fOut := fOut + fStep;
    bMoving := TRUE;
ELSIF fDelta < 0.0 THEN
    IF (0.0 - fStep) < fDelta THEN
        fStep := 0.0 - fDelta;         // 一步到位
    END_IF;
    fOut := fOut - fStep;
    bMoving := TRUE;
END_IF;

// 段 5｜行程边界
IF fOut < 0.0 THEN
    fOut := 0.0;
END_IF;
IF fOut > 100.0 THEN
    fOut := 100.0;
END_IF;
IF (fOut = fCmd) THEN
    bMoving := FALSE;
END_IF;
END_FUNCTION_BLOCK
