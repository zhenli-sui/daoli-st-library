(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineSumpPumpScheduleCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下排水
 * 功能 (Function)       :
 *   井下水仓排水调度核算：按正常涌水量定开泵台数、给出运行占空比与升降水位循环时间。
 *   ① 台数按「涌水量 ×1.2 备用量 ÷ 单泵能力」向上取整，且不小于 1；
 *      直接取整（舍去小数）在 1.9 台时只开 1 台，水位缓慢上升，半小时后才报警；
 *   ② 占空比的分母是「实际开泵的总能力」，不是单泵能力乘装机台数——
 *      备用泵不参运行时算进去会让占空比虚低，运行人员据此以为余量充足；
 *   ③ 抽干时间在「泵总能力 ≤ 涌水量」时无解（水位只涨不落），必须回 bCapable=FALSE，
 *      不能返回一个巨大的正数让人误以为能排干。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016) 第 275~278 条
 *                         （排水设备能力与备用泵）；GB 50451-2019 第 6 章
 *                         （井下排水系统设计）；《矿山机械》第 4 章离心泵工况
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 流量 m³/h，容积 m³，时间 h；水位百分比 0~100
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rInflow      : REAL ｜ 正常涌水量 m³/h
// [IN ] rPumpCap     : REAL ｜ 单泵额定排量 m³/h
// [IN ] nPumpInstalled : INT ｜ 装机台数（含备用）
// [IN ] nPumpRunning : INT ｜ 允许同时运行台数（供电与管路限制）
// [IN ] rSumpVolume  : REAL ｜ 水仓总容积 m³
// [IN ] rStartLevel  : REAL ｜ 启泵水位 %
// [IN ] rStopLevel   : REAL ｜ 停泵水位 %
// [OUT] nPumpsNeeded : INT  ｜ 需要的运行台数（含 1.2 备用量）
// [OUT] rDuty        : REAL ｜ 运行占空比 %
// [OUT] rRiseHours   : REAL ｜ 停泵后水位从停泵位升到启泵位的小时数
// [OUT] rDrainHours  : REAL ｜ 开泵后从启泵位降到停泵位的小时数
// [OUT] bCapable     : BOOL ｜ 排水能力大于涌水量
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: n = ceil(1.2*Qin/Qcap)；duty = Qin/(n*Qcap)；
//                     rise = V*(start-stop)/100/Qin；drain = V*(...)/(n*Qcap-Qin)
// 调用示例 / usage:
//   bOk := FC_DL_MineSumpPumpScheduleCalc(rInflow := 180.0, rPumpCap := 150.0,
//            nPumpInstalled := 4, nPumpRunning := 3, rSumpVolume := 1200.0,
//            rStartLevel := 80.0, rStopLevel := 30.0, nPumpsNeeded => nN,
//            rDuty => rD, rRiseHours => rR, rDrainHours => rDr,
//            bCapable => bC, bBad => bB);
// 扫描周期 / scan:  涌水量变化 >20% 或增减泵时重算；否则每班算一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineSumpPumpScheduleCalc : BOOL
VAR_INPUT
    rInflow       : REAL;   // 正常涌水 / Normal inflow
    rPumpCap      : REAL;   // 单泵能力 / Pump capacity
    nPumpInstalled : INT;   // 装机台数 / Installed pumps
    nPumpRunning  : INT;    // 可同时运行 / Concurrently allowed
    rSumpVolume   : REAL;   // 水仓容积 / Sump volume
    rStartLevel   : REAL;   // 启泵水位 / Start level
    rStopLevel    : REAL;   // 停泵水位 / Stop level
END_VAR
VAR_OUTPUT
    nPumpsNeeded : INT;    // 需要台数 / Pumps needed
    rDuty        : REAL;   // 占空比 / Duty cycle
    rRiseHours   : REAL;   // 升水位时间 / Rise time
    rDrainHours  : REAL;   // 降水位时间 / Drain time
    bCapable     : BOOL;   // 能力足够 / Capability sufficient
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNeed    : REAL;   // 需求能力 / Required capacity
    rBuffer  : REAL;   // 有效缓冲容积 / Effective buffer
    rUnused  : REAL;   // 未用中间量 / Scratch
END_VAR
VAR CONSTANT
    DL_RESERVE : REAL := 1.2;    // 备用系数
    DL_PCT     : REAL := 100.0;  // 百分比
END_VAR

FC_DL_MineSumpPumpScheduleCalc := FALSE;
nPumpsNeeded := 0; rDuty := 0.0; rRiseHours := 0.0; rDrainHours := 0.0;
bCapable := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rInflow < 0.0) OR (rPumpCap <= 0.0) OR (nPumpInstalled < 1) OR
   (nPumpRunning < 1) OR (nPumpRunning > nPumpInstalled) OR
   (rSumpVolume <= 0.0) OR (rStartLevel <= rStopLevel) OR
   (rStartLevel > 100.0) OR (rStopLevel < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜需要的台数：向上取整，且不超过可同时运行台数
rNeed := rInflow * DL_RESERVE / rPumpCap;
nPumpsNeeded := REAL_TO_INT(rNeed);
IF (INT_TO_REAL(nPumpsNeeded) < rNeed) THEN
    nPumpsNeeded := nPumpsNeeded + 1;    // 手工向上取整，避免 TRUNC 语义差异
END_IF;
IF nPumpsNeeded < 1 THEN
    nPumpsNeeded := 1;
END_IF;
IF nPumpsNeeded > nPumpRunning THEN
    nPumpsNeeded := nPumpRunning;
END_IF;

// 段 3｜占空比：分母为实际开泵能力（备用泵不计）
rDuty := rInflow * DL_PCT / (INT_TO_REAL(nPumpsNeeded) * rPumpCap);

// 段 4｜水位循环时间；排水能力不足时不给假数
rBuffer := rSumpVolume * (rStartLevel - rStopLevel) / DL_PCT;

IF rInflow > 0.0 THEN
    rRiseHours := rBuffer / rInflow;
ELSE
    rRiseHours := 0.0;    // 无涌水，水位不涨
END_IF;

rUnused := INT_TO_REAL(nPumpsNeeded) * rPumpCap - rInflow;
IF rUnused > 0.0 THEN
    rDrainHours := rBuffer / rUnused;
    bCapable := TRUE;
ELSE
    rDrainHours := 0.0;
    bCapable := FALSE;     // 只涨不落
END_IF;

FC_DL_MineSumpPumpScheduleCalc := TRUE;
END_FUNCTION
