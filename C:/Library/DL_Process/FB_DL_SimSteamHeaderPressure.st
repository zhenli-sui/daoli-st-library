(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSteamHeaderPressure
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   蒸汽母管压力动态：按理想气体压缩性做质量平衡积分，输出母管压力、失衡流量与
 *   安全阀泄放量。用于锅炉负荷分配、减温减压回路与联锁压力保护的仿真激励。
 *   ① 压力不是"流量直接决定"的：dP/dt ∝ (m_in − m_out)/V，容器越大压力越"钝"，
 *      同一台锅炉给小母管与大母管供汽，压力响应差一个数量级——模型必须带容积；
 *   ② 温度用饱和温度近似（由压力查表太重），本件让调用方传温度，避免内置巨大表；
 *   ③ 安全阀是"最后一层"：超设定压力才动作，且泄放量按比例开度，不能写成瞬间归零，
 *      否则联锁逻辑在仿真里永远看不到"压力缓降"的过程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锅炉原理》（清华版）第 6 章
 *                         蓄热与压力动态、GB/T 16508 锅壳锅炉安全阀整定要求、
 *                         IAPWS-IF97 干饱和蒸汽气体常数 R=461.5 J/(kg·K)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 固定周期调用；流量 kg/s、容积 m³、压力 kPa、温度 ℃
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rInKgS     : REAL ｜ 进汽流量（kg/s）
// [IN ] rDemandKgS : REAL ｜ 各用户需求合计（kg/s）
// [IN ] rVesselM3  : REAL ｜ 母管+汽包等效容积（m³）>0
// [IN ] rTempC     : REAL ｜ 蒸汽温度（℃），常规饱和温度
// [IN ] rDtS       : REAL ｜ 仿真步长（s）>0
// [IN ] rP0Kpa     : REAL ｜ 压力初值（kPa abs）
// [IN ] rPsetKpa   : REAL ｜ 安全阀整定压力（kPa abs）
// [IN ] rReliefMax : REAL ｜ 安全阀全开泄放量（kg/s）
// [IN ] rReliefBand: REAL ｜ 起跳带宽（kPa），超整定后线性开度
// [OUT] rPressKpa  : REAL ｜ 母管压力（kPa abs）
// [OUT] rImbalKgS  : REAL ｜ 失衡流量（kg/s，正为进大于出）
// [OUT] rReliefKgS : REAL ｜ 安全阀泄放量（kg/s）
// [OUT] bRelieving : BOOL ｜ 安全阀动作中
// [OUT] bBad       : BOOL ｜ 容积/步长/整定压力非法
// ============================================================================
FUNCTION_BLOCK FB_DL_SimSteamHeaderPressure
VAR_INPUT
    rInKgS      : REAL;   // 进汽 / Steam in
    rDemandKgS  : REAL;   // 需求 / Demand
    rVesselM3   : REAL;   // 容积 / Volume
    rTempC      : REAL;   // 温度 / Temperature
    rDtS        : REAL;   // 步长 / Step
    rP0Kpa      : REAL;   // 初值 / Initial pressure
    rPsetKpa    : REAL;   // 整定 / Set pressure
    rReliefMax  : REAL;   // 泄放能力 / Relief capacity
    rReliefBand : REAL;   // 起跳带 / Relief band
END_VAR
VAR_OUTPUT
    rPressKpa   : REAL;   // 压力 / Pressure
    rImbalKgS   : REAL;   // 失衡 / Imbalance
    rReliefKgS  : REAL;   // 泄放 / Relief flow
    bRelieving  : BOOL;   // 泄放中 / Relieving
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    bInit       : BOOL;   // 初始化 / Initialised
    rP          : REAL;   // 压力 Pa / Pressure in Pa
    rT          : REAL;   // 温度 K / Temperature in K
    rOpen       : REAL;   // 开度 0..1 / Lift
    rNet        : REAL;   // 净流量 / Net flow
END_VAR
VAR CONSTANT
    DL_R_STEAM  : REAL := 461.5;   // 气体常数 / Gas constant
    DL_KPA      : REAL := 1000.0;  // kPa→Pa
    DL_T_K      : REAL := 273.15;  // 摄氏→开氏
    DL_P_MIN    : REAL := 10.0;    // 压力下限 kPa / Floor
END_VAR

bBad := FALSE;
bRelieving := FALSE;
rReliefKgS := 0.0;

// 段 1｜入参校验
IF (rVesselM3 <= 0.0) OR (rDtS <= 0.0) OR (rPsetKpa <= 0.0) THEN
    bBad := TRUE;
    rPressKpa := rP;
    RETURN;
END_IF;
IF (rReliefBand <= 0.0) OR (rReliefMax < 0.0) THEN
    bBad := TRUE;
    rPressKpa := rP;
    RETURN;
END_IF;

// 段 2｜初值
IF NOT bInit THEN
    rP := rP0Kpa * DL_KPA;
    bInit := TRUE;
END_IF;

rT := rTempC + DL_T_K;
IF rT < 273.15 THEN
    rT := 273.15;
END_IF;

// 段 3｜安全阀：超整定按带宽线性开，达到整定+带宽即全开
rOpen := 0.0;
IF rP > (rPsetKpa * DL_KPA) THEN
    rOpen := (rP - rPsetKpa * DL_KPA) / (rReliefBand * DL_KPA);
    IF rOpen > 1.0 THEN
        rOpen := 1.0;
    END_IF;
END_IF;
rReliefKgS := rReliefMax * rOpen;
bRelieving := (rOpen > 0.0);

// 段 4｜质量平衡 → 压力积分（理想气体：dP/dt = (m_in−m_out)·R·T/V）
rNet := rInKgS - rDemandKgS - rReliefKgS;
rP := rP + rDtS * rNet * DL_R_STEAM * rT / rVesselM3;

// 段 5｜压力下限保护：真空在蒸汽系统里意味着模型或工况失配，夹住并保持
IF rP < (DL_P_MIN * DL_KPA) THEN
    rP := DL_P_MIN * DL_KPA;
END_IF;

rImbalKgS := rNet;
rPressKpa := rP / DL_KPA;
END_FUNCTION_BLOCK
