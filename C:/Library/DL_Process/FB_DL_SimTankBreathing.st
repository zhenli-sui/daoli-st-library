(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimTankBreathing
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   常压/低压储罐"呼吸"量仿真：温度变化引起气相空间膨胀/收缩（热呼吸）+ 液位变化
 *   引起的气相体积置换（工作呼吸），输出瞬时呼吸流量与累计量。
 *   ① 热呼吸量正比于**气相空间体积**而非罐容积：满罐几乎不热呼吸，半罐最严重，
 *      按罐容积算会高估 2~3 倍；
 *   ② 液位下降（抽料）是吸气，不是呼气——方向搞反会让呼吸阀/氮封联锁反向动作；
 *   ③ 累计量必须分"吸入/呼出"两路：只记净量会在往复呼吸下得到接近 0 的假象，
 *      而呼吸阀膜片疲劳取决于累计行程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 API 2000 第 7 版第 4.3 节
 *                         （热效应呼吸量计算）、GB 50160 石油化工企业设计防火标准
 *                         第 6.3 节（呼吸阀与氮封）；理想气体等压膨胀式 ΔV = V·ΔT/T
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 体积 m³、温度 ℃、温变率 K/s、液位变化率 m³/s
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rVapM3     : REAL ｜ 气相空间体积（m³）>0
// [IN ] rTempC     : REAL ｜ 气相温度（℃）
// [IN ] rDtempKps  : REAL ｜ 温度变化率（K/s），正为升温
// [IN ] rLevelM3ps : REAL ｜ 液位体积变化率（m³/s），正为进液
// [IN ] rDtS       : REAL ｜ 步长（s）>0
// [OUT] rBreathM3h : REAL ｜ 瞬时呼吸流量（m³/h），正=呼出（排向大气/回收）
// [OUT] rThermM3h  : REAL ｜ 其中热呼吸分量（m³/h）
// [OUT] rWorkM3h   : REAL ｜ 其中工作呼吸分量（m³/h）
// [OUT] bExhaling  : BOOL ｜ 当前为呼出
// [OUT] rCumOutM3  : REAL ｜ 累计呼出（m³）
// [OUT] rCumInM3   : REAL ｜ 累计吸入（m³）
// [OUT] bBad       : BOOL ｜ 体积/步长/温度非法
// 计算口径 / formula: 热呼吸 = V·(dT/dt)/T；工作呼吸 = −液位变化率（进液挤气为呼出）
// 调用示例 / usage:
//   fbBr(rVapM3 := 40.0, rTempC := 35.0, rDtempKps := 0.002, rLevelM3ps := 0.0, rDtS := 1.0);
//   rFlow := fbBr.rBreathM3h;
// 扫描周期 / scan:  1 s 周期；累计量随运行时间增长，切换批次时需复位实例
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 精度足够
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimTankBreathing
VAR_INPUT
    rVapM3     : REAL;    // 气相体积 / Vapour space
    rTempC     : REAL;    // 温度 / Temperature
    rDtempKps  : REAL;    // 温变率 / Temperature rate
    rLevelM3ps : REAL;    // 液位变化 / Level rate
    rDtS       : REAL;    // 步长 / Step
END_VAR
VAR_OUTPUT
    rBreathM3h : REAL;    // 呼吸流量 / Breathing flow
    rThermM3h  : REAL;    // 热呼吸 / Thermal part
    rWorkM3h   : REAL;    // 工作呼吸 / Working part
    bExhaling  : BOOL;    // 呼出 / Exhaling
    rCumOutM3  : REAL;    // 累计呼出 / Cumulative out
    rCumInM3   : REAL;    // 累计吸入 / Cumulative in
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    rTk        : REAL;    // 温度 K / Temperature in K
    rQm3s      : REAL;    // 净流量 m³/s / Net flow
    rOutAcc    : REAL;    // 累计呼出 / Out accumulator
    rInAcc     : REAL;    // 累计吸入 / In accumulator
END_VAR
VAR CONSTANT
    DL_T_K     : REAL := 273.15;  // 摄氏→开氏
    DL_SEC_H   : REAL := 3600.0;  // 秒/小时
    DL_T_MIN_K : REAL := 200.0;   // 温度下限 K / Min temperature
END_VAR

bBad := FALSE;

// 段 1｜入参校验
IF (rVapM3 <= 0.0) OR (rDtS <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rTk := rTempC + DL_T_K;
IF rTk < DL_T_MIN_K THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜热呼吸：等压膨胀 ΔV/Δt = V·(dT/dt)/T
rThermM3h := rVapM3 * rDtempKps / rTk * DL_SEC_H;

// 段 3｜工作呼吸：进液挤占气相空间 → 呼出（取负号使"呼出为正"）
rWorkM3h := -rLevelM3ps * DL_SEC_H;

// 段 4｜合成、方向与累计
rQm3s := (rThermM3h + rWorkM3h) / DL_SEC_H;
rBreathM3h := rThermM3h + rWorkM3h;
bExhaling := (rBreathM3h >= 0.0);
IF rBreathM3h >= 0.0 THEN
    rOutAcc := rOutAcc + rQm3s * rDtS;
ELSE
    rInAcc := rInAcc + (-rQm3s) * rDtS;
END_IF;
rCumOutM3 := rOutAcc;
rCumInM3 := rInAcc;
END_FUNCTION_BLOCK
