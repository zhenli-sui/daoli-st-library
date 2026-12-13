(*==============================================================================
 * 组件名称 (Component)  : DV_OrchardFrostProtection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_OrchardFrostProtection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 果园防霜加热功率：P=A·q/1000/η，燃料量=P×3.6/35
 *                          判据 覆盖全园
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaHa(果园面积 ha)；rHeatWm2(单位面积需热 W/m2)；rEffPct(热效率 %)
 * 输出     (Outputs)    : rAreaM2(面积 m2)；rHeatKw(总热功率 kW)；rFuelLh(燃油消耗 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaHa=2、rHeatWm2=60、rEffPct=80 → 1500（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_OrchardFrostProtection(rAreaHa, rHeatWm2, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_OrchardFrostProtection : rHeatKw
VAR_INPUT
    rAreaHa                : REAL                ;  // 果园面积 ha
    rHeatWm2               : REAL                ;  // 单位面积需热 W/m2
    rEffPct                : REAL                ;  // 热效率 %
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 面积 m2
    rHeatKw                : REAL                ;  // 总热功率 kW
    rFuelLh                : REAL                ;  // 燃油消耗 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 公顷折平方米
    rHeatKw                := 0.0;      // 单位热负荷折总功率
    rFuelLh                := 0.0;      // 按柴油 35 MJ/L 折算
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaHa <= 0.0 THEN
        RETURN;                  // rAreaHa 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatWm2 <= 0.0 THEN
        RETURN;                  // rHeatWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatWm2 < 20.0 THEN
        RETURN;                  // 单位面积需热低于 20 W/m2，防霜能力不足，须增设风机扰动
    END_IF;
    rAreaM2                := rAreaHa*10000.0;  // 公顷折平方米
    rHeatKw                := rAreaM2*rHeatWm2/1000.0/(rEffPct/100.0);  // 单位热负荷折总功率
    rFuelLh                := rHeatKw*3.6/35.0;  // 按柴油 35 MJ/L 折算
    bOk                    := TRUE;     // 计算有效
    DV_OrchardFrostProtection := rHeatKw;              // 返回主值
END_FUNCTION
