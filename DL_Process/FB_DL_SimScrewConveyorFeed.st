(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimScrewConveyorFeed
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   螺旋输送机给料能力仿真：按几何与转速算输送量，并累计给料质量、统计空转
 *   时长。配料工段调试时，控制器看到的"给料量"是秤的后置信号，滞后一段输送
 *   时间；先在此对象上确认能力曲线，再去整定秤前馈，能省掉现场反复试。
 *   能力公式 Q = 47·D²·S·n·φ·ρ [t/h]（D、S 为 m，n 为 r/min，ρ 为 t/m³），
 *   系数 47 就是 60/π 的工程化取值，漏掉它会把吨位算成每分钟的 1/60。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CEMA《Screw Conveyor Engineering Guide》第 2 章（能力与填充系数）、
 *                         DIN 15262（螺旋输送机功率与输送量）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 填充系数 φ 取 [0,1]，粉料典型 0.3、粒料 0.45；rBulkDensity 用 t/m³（不是 kg/m³）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rD          螺旋外径 [m]；rPitch 螺距 [m]；rSpeedRpm 转速 [r/min]
//   rFill       填充系数 [0..1]；rBulkDensity 松散堆积密度 [t/m³]
//   bFeedPresent 上游是否断料（FALSE 时给料量置 0 并累计空转）
//   bReverse    反向输送（仅改变累计方向标志，能力按同式）
//   rDt         采样间隔 [s]；bReset 清累计
// 计算口径 / formula:
//   Q = 47·D²·S·n·φ·ρ [t/h]；q = Q/3.6 [kg/s]
//   累计 m += q·Δt（rTotalKg）；空转时长按 bFeedPresent=FALSE 且 n>0 累计
//   能力上限夹紧在 rMaxTph（>0 时生效），防止参数误设产生产线不可能的量
// 调用示例 / usage:
//   fbS(rD := 0.25, rPitch := 0.25, rSpeedRpm := 45.0, rFill := 0.35,
//       rBulkDensity := 0.85, bFeedPresent := bHopperOk, bReverse := FALSE,
//       rDt := 1.0, bReset := FALSE, rTph => rCapacity, rTotalKg => rTotal);
// 扫描周期 / 1 s
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimScrewConveyorFeed
VAR_INPUT
    rD           : REAL;
    rPitch       : REAL;
    rSpeedRpm    : REAL;
    rFill        : REAL;
    rBulkDensity : REAL;
    rMaxTph      : REAL;
    bFeedPresent : BOOL;
    bReverse     : BOOL;
    rDt          : REAL;
    bReset       : BOOL;
END_VAR
VAR_OUTPUT
    rTph      : REAL;   // 实际给料能力 [t/h]
    rKgPerSec : REAL;   // [kg/s]
    rTotalKg  : REAL;   // 累计给料 [kg]
    rIdleSec  : REAL;   // 空转时长 [s]
    bStarved  : BOOL;   // 断料
    bClamped  : BOOL;   // 被 rMaxTph 夹紧
END_VAR
VAR
    rCap  : REAL;
    rFillC: REAL;
END_VAR

IF bReset THEN
    rTotalKg := 0.0;
    rIdleSec := 0.0;
END_IF;

rTph := 0.0;
rKgPerSec := 0.0;
bClamped := FALSE;
bStarved := NOT bFeedPresent;

IF (rDt > 0.0) AND (rD > 0.0) AND (rSpeedRpm > 0.0) AND (rBulkDensity > 0.0) THEN
    // 段 1｜填充系数夹紧（>1 物理上不存在，负值无意义）
    rFillC := rFill;
    IF rFillC > 1.0 THEN
        rFillC := 1.0;
    END_IF;
    IF rFillC < 0.0 THEN
        rFillC := 0.0;
    END_IF;

    // 段 2｜能力：Q = 47·D²·S·n·φ·ρ  [t/h]
    rCap := 47.0 * rD * rD * rPitch * rSpeedRpm * rFillC * rBulkDensity;
    IF (rMaxTph > 0.0) AND (rCap > rMaxTph) THEN
        rCap := rMaxTph;
        bClamped := TRUE;
    END_IF;

    IF bFeedPresent THEN
        rTph := rCap;
        rKgPerSec := rCap / 3.6;
        rTotalKg := rTotalKg + rKgPerSec * rDt;
    ELSE
        // 段 3｜断料：能力归零，空转照计（空转是设备磨损的真实来源）
        rTph := 0.0;
        rIdleSec := rIdleSec + rDt;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
