(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortReeferTempDeviation
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（冷藏箱温度偏差）
 * 功能 (Function)       :
 *   冷藏箱温度偏差积分（°C·h）：单点超限不判坏箱，但累计偏暖会让货损。
 *   现场只设上下限报警，冷机除霜时短时回温反复触发，最后被整体屏蔽——
 *   本件用积分替代瞬时阈值，屏蔽问题消失而货损仍能抓到。
 * 溯源 (Origin)         : 道莅自研 · 依据 <冷藏集装箱温度管理规范> 第 4 节温度偏差 与 <冷链货损判定> 累计暴露
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 温度 °C、时间 h；阈值按货物类型给定（冻货 ±1 °C、果蔬 ±0.5 °C）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rBoxC        箱内实测温度 [°C]
//   rSetC        设定温度 [°C]
//   rBandC       允许偏差带 [°C]
//   rDtS         周期 [s]
//   rAccDegH     调用方保留的累计偏差 [°C·h]
//   rAccLimitDegH 累计上限 [°C·h]
// 计算口径 / formula:
//   dev = max(0, |box-set| - band)            超出允许带的部分
//   acc = acc + dev × dt/3600
//   判定 = acc <= limit（并同时要求瞬时 |box-set| 不超过 3×band）
// 调用示例 / usage:
//   bOk := FC_DL_PortReeferTempDeviation(rBoxC := -17.2, rSetC := -18.0, rBandC := 1.0,
//           rDtS := 10.0, rAccDegH := 2.4, rAccLimitDegH := 6.0,
//           rAccOut => rAcc, rDevC => rDev);
// 扫描周期 / 每 10 s（冷机采样周期）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortReeferTempDeviation : BOOL
VAR_INPUT
    rBoxC        : REAL;  // 箱内温度 [°C]
    rSetC        : REAL;  // 设定 [°C]
    rBandC       : REAL;  // 允许偏差 [°C]
    rDtS         : REAL;  // 周期 [s]
    rAccDegH     : REAL;  // 历史累计 [°C·h]
    rAccLimitDegH: REAL;  // 上限 [°C·h]
END_VAR
VAR_OUTPUT
    rAccOut      : REAL;  // 本周期末累计 [°C·h]
    rDevC        : REAL;  // 本周期超带量 [°C]
    bSpikeFail   : BOOL;  // TRUE = 瞬时超 3 倍带（可能冷机故障）
END_VAR
VAR CONSTANT
    DL_3600  : REAL := 3600.0;
    DL_3     : REAL := 3.0;
    DL_ZERO  : REAL := 0.0;
END_VAR
VAR
    rAbsDev : REAL;
END_VAR

// 段 1｜预置
rAccOut := rAccDegH;
rDevC := 0.0;
bSpikeFail := FALSE;

// 段 2｜偏差量
rAbsDev := ABS(rBoxC - rSetC);
IF rAbsDev > rBandC THEN
    rDevC := rAbsDev - rBandC;
END_IF;

// 段 3｜积分（只积超出带的部分）
IF (rDevC > DL_ZERO) AND (rDtS > DL_ZERO) THEN
    rAccOut := rAccDegH + rDevC * rDtS / DL_3600;
END_IF;

// 段 4｜尖峰保护：瞬时超 3 倍带说明冷机本体问题，不等积分
IF rBandC > DL_ZERO THEN
    IF rAbsDev > DL_3 * rBandC THEN
        bSpikeFail := TRUE;
    END_IF;
END_IF;

FC_DL_PortReeferTempDeviation := (rAccOut <= rAccLimitDegH) AND (NOT bSpikeFail);
END_FUNCTION
