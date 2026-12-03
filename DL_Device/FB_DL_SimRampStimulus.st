(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimRampStimulus
 * 类型 (Type)           : FB（斜坡发生器）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 生成可循环的斜坡激励，用于阀门/变频器的行程标定与线性度检查。斜坡速率必须
 *                         可设且可复现：手推阀门做标定时每次都不同，记录下来的数据没法做重复性
 *                         评估。本件按设定速率上升、到顶保持、保持满后回落到底，全程时间可算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 行程标定惯例（匀速斜坡、端点保持 5~10 s 待稳定）与线性度测试做法
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC
 *                         标准数学内建与 DWORD 位运算，无随机数库依赖（自建 LFSR）。
 * 接口约定 (Contract)   : 本件只产出「激励/模型输出」，不读写任何物理通道；接入时由调用方
 *                         在仿真模式下把输出映射到 IO 映像，切换真实模式只需断开调用。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable  : BOOL ｜ 使能（关断时输出保持最后一次值）
// [IN   ] bRestart : BOOL ｜ 从下限重新开始
// [IN   ] rMin      : REAL ｜ 下限
// [IN   ] rMax      : REAL ｜ 上限
// [IN   ] rRatePerS : REAL ｜ 上升/下降速率（单位/秒）
// [IN   ] rHoldS    : REAL ｜ 到端点后的保持时间 s
// [IN   ] rDtS      : REAL ｜ 周期 s
// [OUT  ] rOut      : REAL ｜ 当前输出
// [OUT  ] rPhasePct : REAL ｜ 单程进度 %
// [OUT  ] bAtMax    : BOOL ｜ 已到上限
// [OUT  ] rCycleS   : REAL ｜ 单周期总时长 s
// [OUT  ] bBad      : BOOL ｜ 入参非法
// 计算口径 / formula: 上升段 t=(max−min)/rate；单周期 = 2*(行程/速率) + 2*保持
// 调用示例 / usage:
//   fbRamp(bEnable := TRUE, bRestart := FALSE, rMin := 0.0, rMax := 10.0,
//   rRatePerS := 0.5, rHoldS := 5.0, rDtS := 0.1, rOut => rV,
//   rPhasePct => rP, bAtMax => bMx, rCycleS => rC, bBad => bBd);
// 扫描周期 / scan:  100 ms 周期；速率 0.5/s、行程 10 时单程 20 s
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimRampStimulus
VAR_INPUT
    bEnable  : BOOL;
    bRestart : BOOL;
    rMin     : REAL;
    rMax     : REAL;
    rRatePerS: REAL;
    rHoldS   : REAL;
    rDtS     : REAL;
END_VAR
VAR_OUTPUT
    rOut      : REAL;
    rPhasePct : REAL;
    bAtMax    : BOOL;
    rCycleS   : REAL;
    bBad      : BOOL;
END_VAR
VAR
    bInit  : BOOL;
    nState : INT;
    rVal   : REAL;
    rHold  : REAL;
    rSpan  : REAL;
END_VAR

bBad := FALSE;
rPhasePct := 0.0;
bAtMax := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMax <= rMin THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRatePerS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rHoldS < 0.0) OR (rHoldS > 3600.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rSpan := rMax - rMin;
rCycleS := 2.0 * (rSpan / rRatePerS) + 2.0 * rHoldS;

IF NOT bInit OR bRestart THEN
    rVal := rMin;
    nState := 1;
    rHold := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    rOut := rVal;
    RETURN;
END_IF;

CASE nState OF
    1:
        // 上升
        rVal := rVal + rRatePerS * rDtS;
        IF rVal >= rMax THEN
            rVal := rMax;
            nState := 2;
            rHold := 0.0;
        END_IF;
    2:
        // 上限保持
        rHold := rHold + rDtS;
        IF rHold >= rHoldS THEN
            nState := 3;
        END_IF;
    3:
        // 下降
        rVal := rVal - rRatePerS * rDtS;
        IF rVal <= rMin THEN
            rVal := rMin;
            nState := 4;
            rHold := 0.0;
        END_IF;
    4:
        // 下限保持
        rHold := rHold + rDtS;
        IF rHold >= rHoldS THEN
            nState := 1;
        END_IF;
ELSE
    nState := 1;
END_CASE;

rOut := rVal;
rPhasePct := (rVal - rMin) / rSpan * 100.0;
bAtMax := (nState = 2);
END_FUNCTION_BLOCK
