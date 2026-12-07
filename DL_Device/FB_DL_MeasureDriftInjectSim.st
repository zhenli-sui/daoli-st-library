(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MeasureDriftInjectSim
 * 类型 (Type)           : FB（仿真：测量通道漂移/增益误差/量化注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·传感器故障注入
 * 功能 (Function)       : 把"仪表慢慢变坏"这件事做成可复现的注入器。四种模式：
 *                         固定偏置（零点跑）、线性漂移（按小时累积）、增益误差
 *                         （量程比例失真）、量化（分辨率不足）。四者的工程含义不同：
 *                         偏置可被单点校准吃掉，增益误差必须两点校准，漂移会随时长
 *                         增大，量化带来的误差与真值无关（永远的台阶）。注入是加在
 *                         真值上的，因此"真值—测量值"可同时输出，便于算残差。
 *                         末位钳位到量程内并置 bClamped，避免制造物理上不可能的读数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JJF 1001 通用计量术语
 *                         （偏置/增益/分辨力）与变送器长期稳定性指标定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rMeasured 已含全部启用的误差项；rResidual = rMeasured -
 *                         rTrue 供算法侧算残差。nMode 可位或叠加（bit0 偏置、
 *                         bit1 漂移、bit2 增益、bit3 量化）。nCycleMs 用于漂移积分。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable       : BOOL ｜ 使能注入（FALSE 时直通）
// [IN   ] rTrue         : REAL ｜ 真实工程量
// [IN   ] nMode         : INT  ｜ 误差位掩码：1 偏置 / 2 漂移 / 4 增益 / 8 量化
// [IN   ] rBias         : REAL ｜ 固定偏置（工程量）
// [IN   ] rDriftPerHour : REAL ｜ 每小时漂移量（工程量/h）
// [IN   ] rGainErrPct   : REAL ｜ 增益误差（%，正为读大）
// [IN   ] rQuanStep     : REAL ｜ 量化台阶（工程量，0 视为不量化）
// [IN   ] rRangeLo      : REAL ｜ 量程下限
// [IN   ] rRangeHi      : REAL ｜ 量程上限
// [IN   ] nCycleMs      : INT  ｜ 任务周期（ms），漂移积分用
// [OUT  ] rMeasured     : REAL ｜ 注入后的测量值（已钳位）
// [OUT  ] rResidual     : REAL ｜ 测量值 - 真值
// [OUT  ] rDriftAcc     : REAL ｜ 累计漂移量
// [OUT  ] bClamped      : BOOL ｜ 已触及量程边界
// [OUT  ] nFlagMask     : INT  ｜ 本次生效的误差位（与 nMode 比对可查配置错误）
// 调用示例 / usage:
//   fbDrift(bEnable := TRUE, rTrue := rFlow, nMode := 3, rBias := 0.8,
//           rDriftPerHour := 0.05, rGainErrPct := 0.0, rQuanStep := 0.01,
//           rRangeLo := 0.0, rRangeHi := 100.0, nCycleMs := 100);
//   rShown := fbDrift.rMeasured;
// 扫描周期 / scan:   每周期调用；漂移按 nCycleMs 积分，周期变化会改变漂移速率
// 运行环境 / env:   IEC 61131-3 标准 ST；仅用 REAL 四则与 TRUNC，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MeasureDriftInjectSim
VAR_INPUT
    bEnable       : BOOL;
    rTrue         : REAL;
    nMode         : INT := 3;
    rBias         : REAL := 0.0;
    rDriftPerHour : REAL := 0.0;
    rGainErrPct   : REAL := 0.0;
    rQuanStep     : REAL := 0.0;
    rRangeLo      : REAL := 0.0;
    rRangeHi      : REAL := 100.0;
    nCycleMs      : INT := 100;
END_VAR
VAR_OUTPUT
    rMeasured : REAL;
    rResidual : REAL;
    rDriftAcc : REAL;
    bClamped  : BOOL;
    nFlagMask : INT;
END_VAR
VAR
    rWork : REAL;
    rQs   : REAL;
    nHrMs : REAL;
END_VAR

rMeasured := rTrue;
rResidual := 0.0;
bClamped := FALSE;
nFlagMask := 0;

IF NOT bEnable THEN
    rDriftAcc := 0.0;
    RETURN;
END_IF
IF (nCycleMs < 1) OR (rRangeHi <= rRangeLo) THEN
    RETURN;
END_IF

rWork := rTrue;

// bit0 固定偏置
IF (nMode AND 1) <> 0 THEN
    rWork := rWork + rBias;
    nFlagMask := nFlagMask OR 1;
END_IF

// bit1 线性漂移（按小时积分，累计量单独输出便于做漂移速率校验）
IF (nMode AND 2) <> 0 THEN
    nHrMs := INT_TO_REAL(nCycleMs) / 3600000.0;
    rDriftAcc := rDriftAcc + rDriftPerHour * nHrMs;
    rWork := rWork + rDriftAcc;
    nFlagMask := nFlagMask OR 2;
END_IF

// bit2 增益误差（相对真值比例，注意不是相对量程——相对量程是另一种错误）
IF (nMode AND 4) <> 0 THEN
    rWork := rWork * (1.0 + rGainErrPct / 100.0);
    nFlagMask := nFlagMask OR 4;
END_IF

// bit3 量化：向下取整到台阶，模拟分辨率不足（永远是台阶差，不随真值连续）
IF (nMode AND 8) <> 0 THEN
    IF rQuanStep > 0.0 THEN
        rQs := TRUNC(rWork / rQuanStep) * rQuanStep;
        rWork := rQs;
        nFlagMask := nFlagMask OR 8;
    END_IF
END_IF

// 量程钳位：物理上不可能的读数不制造，只标记
IF rWork > rRangeHi THEN
    rWork := rRangeHi;
    bClamped := TRUE;
ELSIF rWork < rRangeLo THEN
    rWork := rRangeLo;
    bClamped := TRUE;
END_IF

rMeasured := rWork;
rResidual := rWork - rTrue;

END_FUNCTION_BLOCK
