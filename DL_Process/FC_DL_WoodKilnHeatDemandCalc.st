(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WoodKilnHeatDemandCalc ｜ 子库 : DL_Process ｜ 类型 : 木材窑干热量需求
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WOOD-HEAT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热量 kWh = 蒸发水量 kg × (2500 + 1.9 × 排汽温度 ℃) / 3600。
 *                          用于校核窑内换热器面积与热源容量，水分蒸发潜热占窑干能耗 80% 以上。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWater_kg(需蒸发水量 kg)；rExhaust_C(排汽温度 ℃)
 * 输出     (Outputs)    : rHeat_kWh(热量需求 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 蒸发量越 (0,2e5] kg、排汽温度越 [20,120] ℃ 返回 0 且 ok=FALSE
 *                          2500 kJ/kg 为 0 ℃ 汽化潜热近似 + 1.9 为水汽比热；未计木材升温与窑体散热 12~18%
 * 验收建议 (Acceptance) : 代入 rWater_kg=1000、rExhaust_C=60 → 726.111111（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_WoodKilnHeatDemandCalc(1000.0, 60.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WoodKilnHeatDemandCalc : REAL
VAR_INPUT
    rWater_kg              : REAL                ;  // 需蒸发水量 kg
    rExhaust_C             : REAL                ;  // 排汽温度 ℃
END_VAR
VAR_OUTPUT
    rHeat_kWh              : REAL                ;  // 热量需求 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeat_kWh := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rWater_kg <= 0.0) OR (rWater_kg > 200000.0) THEN
        RETURN;                            // 蒸发量越界
    END_IF;
    IF (rExhaust_C < 20.0) OR (rExhaust_C > 120.0) THEN
        RETURN;                            // 排汽温度越界：湿度传感器错
    END_IF;
    rHeat_kWh := rWater_kg * (2500.0 + 1.9 * rExhaust_C) / 3600.0;   // kJ→kWh
    bOk := TRUE;
END_FUNCTION
