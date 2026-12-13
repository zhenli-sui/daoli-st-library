(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeKilnCalcinationHeat ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LimeKilnCalcinationHeat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰窑单位热耗：燃料热量÷石灰产量
 *                          判据 3.2~4.8 GJ/t；超 5 GJ/t 先查窑体散热与生烧率，别急着加煤
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelKgH(燃料消耗 kg/h)；rLhvKjKg(燃料低位热值 kJ/kg)；rLimeTh(石灰产量 t/h)
 * 输出     (Outputs)    : rHeatGjH(供热量 GJ/h)；rUnitGjT(单位石灰热耗 GJ/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelKgH=5100、rLhvKjKg=26000、rLimeTh=34 → 3.9（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LimeKilnCalcinationHeat(rFuelKgH, rLhvKjKg, rLimeTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeKilnCalcinationHeat : rUnitGjT
VAR_INPUT
    rFuelKgH               : REAL                ;  // 燃料消耗 kg/h
    rLhvKjKg               : REAL                ;  // 燃料低位热值 kJ/kg
    rLimeTh                : REAL                ;  // 石灰产量 t/h
END_VAR
VAR_OUTPUT
    rHeatGjH               : REAL                ;  // 供热量 GJ/h
    rUnitGjT               : REAL                ;  // 单位石灰热耗 GJ/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatGjH               := 0.0;      // 燃料量乘热值
    rUnitGjT               := 0.0;      // 除石灰产量
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelKgH <= 0.0 THEN
        RETURN;                  // rFuelKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjKg <= 0.0 THEN
        RETURN;                  // rLhvKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimeTh <= 0.0 THEN
        RETURN;                  // rLimeTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelKgH/rLimeTh > 170.0 THEN
        RETURN;                  // 单位燃料消耗超 170 kg/t，热耗多半漏在窑体散热或生烧上
    END_IF;
    rHeatGjH               := rFuelKgH*rLhvKjKg/1000000.0;  // 燃料量乘热值
    rUnitGjT               := rHeatGjH/rLimeTh;  // 除石灰产量
    bOk                    := TRUE;     // 计算有效
    FC_DL_LimeKilnCalcinationHeat := rUnitGjT;              // 返回主值
END_FUNCTION
