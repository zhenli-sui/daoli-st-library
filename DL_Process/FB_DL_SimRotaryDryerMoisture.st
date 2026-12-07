(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimRotaryDryerMoisture
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   回转干燥机水分仿真：由热风带走的热量反算蒸发量，再按干基物料平衡推出口
 *   含水率。干燥是"热量决定水量"的单向过程，先算热量再算水，比先假设定出口
 *   含水率再反算热耗稳健得多。
 *   含水率一律用湿基（w/w，0..1）并在注释里写明；湿基与干基混用是本行业最常见
 *   的量级错：同一物料 w=0.3（湿基）对应干基 0.43，差 43%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《干燥技术手册》（化学工业出版社）第 3 章 物料与热量衡算、
 *                         Treybal《Mass-Transfer Operations》第 7 章（对流干燥）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 含水率入参为湿基 0..1；rLatent 用 100 °C 附近汽化潜热 2257 kJ/kg，低温干燥须上调
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rWetKgS    湿物料处理量 [kg/s]；rWin 进料湿基含水率 [0..0.9]
//   rAirKgS    干空气质量流量 [kg/s]；rCpAir 湿空气比热 [kJ/(kg·K)]，典型 1.02
//   rTin/rTout 热风进/出干燥机温度 [°C]
//   rLatent    汽化潜热 [kJ/kg]；rLossFrac 散热损失比例 [0..0.5]
//   rWoutMax   出口含水率上限（超标置 bWetOutOfSpec）
//   rW0/rDt    初始含水率与采样间隔 [s]；bReset 复位
// 计算口径 / formula:
//   Q = ṁ_air·cp·(Tin-Tout)·(1-loss)   [kW]
//   W = Q / rLatent                     [kg/s]
//   干料 m_s = ṁ_wet·(1-w_in)；水 m_w -= W·Δt；w_out = m_w/(m_w+m_s)
//   Tin<=Tout 时无传热驱动力，W=0 并置 bNoDrive
// 调用示例 / usage:
//   fbD(rWetKgS := 0.8, rWin := 0.28, rAirKgS := 3.2, rCpAir := 1.02,
//       rTin := 160.0, rTout := 85.0, rLatent := 2257.0, rLossFrac := 0.08,
//       rWoutMax := 0.10, rW0 := 0.28, rDt := 1.0, bReset := FALSE,
//       rWout => rW, rEvapKgS => rEvap, bWetOutOfSpec => bWet);
// 扫描周期 / 1~5 s（热惯性分钟级）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimRotaryDryerMoisture
VAR_INPUT
    rWetKgS   : REAL;
    rWin      : REAL;
    rAirKgS   : REAL;
    rCpAir    : REAL;
    rTin      : REAL;
    rTout     : REAL;
    rLatent   : REAL;
    rLossFrac : REAL;
    rWoutMax  : REAL;
    rW0       : REAL;
    rDt       : REAL;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    rWout         : REAL;   // 出口湿基含水率
    rEvapKgS      : REAL;   // 蒸发速率 [kg/s]
    rTotalEvapKg  : REAL;   // 累计蒸发 [kg]
    rQkw          : REAL;   // 有效传热功率 [kW]
    bWetOutOfSpec : BOOL;
    bNoDrive      : BOOL;   // 无传热温差
END_VAR
VAR
    rSolid : REAL;
    rWater : REAL;
    rW     : REAL;
    rW0C   : REAL;
    rLoss  : REAL;
END_VAR

IF bReset THEN
    rW0C := rW0;
    IF rW0C > 0.9 THEN
        rW0C := 0.9;
    END_IF;
    IF rW0C < 0.0 THEN
        rW0C := 0.0;
    END_IF;
    rWater := rWetKgS * rW0C;
    rSolid := rWetKgS * (1.0 - rW0C);
    rTotalEvapKg := 0.0;
END_IF;

rEvapKgS := 0.0;
rQkw := 0.0;
bNoDrive := FALSE;

// 段 1｜热平衡：先算能蒸多少水
IF rTin > rTout THEN
    IF (rAirKgS > 0.0) AND (rLatent > 0.0) AND (rDt > 0.0) THEN
        rLoss := rLossFrac;
        IF rLoss > 0.5 THEN
            rLoss := 0.5;
        END_IF;
        IF rLoss < 0.0 THEN
            rLoss := 0.0;
        END_IF;
        rQkw := rAirKgS * rCpAir * (rTin - rTout) * (1.0 - rLoss);
        rEvapKgS := rQkw / rLatent;

        // 段 2｜物料平衡：蒸发量不得超过当前含水量
        rW := rEvapKgS * rDt;
        IF rW > rWater THEN
            rW := rWater;
            IF rDt > 0.0 THEN
                rEvapKgS := rW / rDt;
            END_IF;
        END_IF;
        rWater := rWater - rW;
        IF rWater < 0.0 THEN
            rWater := 0.0;
        END_IF;
        rTotalEvapKg := rTotalEvapKg + rW;
    END_IF;
ELSE
    bNoDrive := TRUE;
END_IF;

// 段 3｜出口湿基含水率（分母为总湿料，不是干料）
IF (rWater + rSolid) > 1.0E-9 THEN
    rWout := rWater / (rWater + rSolid);
ELSE
    rWout := 0.0;
END_IF;
bWetOutOfSpec := (rWout > rWoutMax) AND (rWoutMax > 0.0);
END_FUNCTION_BLOCK
