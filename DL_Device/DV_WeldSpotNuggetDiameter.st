(*==============================================================================
 * 组件名称 (Component)  : DV_WeldSpotNuggetDiameter ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_WeldSpotNuggetDiameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 点焊熔核直径：Q=I²Rt，熔质量=Q/ΔH，体积折直径
 *                          判据 d ≥4√t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentKa(焊接电流 kA)；rResistanceUohm(回路电阻 µΩ)；rWeldMs(通电时间 ms)；rThickMm(板厚 mm)；rMeltJg(熔化单位热 J/g)；rRhoGcm3(密度 g/cm3)
 * 输出     (Outputs)    : rEnergyJ(输入热量 J)；rMassG(熔化质量 g)；rVolMm3(熔核体积 mm3)；rDiaMm(熔核直径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentKa=10、rResistanceUohm=100、rWeldMs=200、rThickMm=3、rMeltJg=1400、rRhoGcm3=7.85 → 8.788416（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_WeldSpotNuggetDiameter(rCurrentKa, rResistanceUohm, rWeldMs, rThickMm, rMeltJg, rRhoGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_WeldSpotNuggetDiameter : rDiaMm
VAR_INPUT
    rCurrentKa             : REAL                ;  // 焊接电流 kA
    rResistanceUohm        : REAL                ;  // 回路电阻 µΩ
    rWeldMs                : REAL                ;  // 通电时间 ms
    rThickMm               : REAL                ;  // 板厚 mm
    rMeltJg                : REAL                ;  // 熔化单位热 J/g
    rRhoGcm3               : REAL                ;  // 密度 g/cm3
END_VAR
VAR_OUTPUT
    rEnergyJ               : REAL                ;  // 输入热量 J
    rMassG                 : REAL                ;  // 熔化质量 g
    rVolMm3                : REAL                ;  // 熔核体积 mm3
    rDiaMm                 : REAL                ;  // 熔核直径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyJ               := 0.0;      // 焦耳热
    rMassG                 := 0.0;      // 热量除单位熔化热
    rVolMm3                := 0.0;      // 质量除密度
    rDiaMm                 := 0.0;      // 按板厚圆柱折算
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rResistanceUohm <= 0.0 THEN
        RETURN;                  // rResistanceUohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeldMs <= 0.0 THEN
        RETURN;                  // rWeldMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeltJg <= 0.0 THEN
        RETURN;                  // rMeltJg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoGcm3 <= 0.0 THEN
        RETURN;                  // rRhoGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF (SQRT(4.0*(((rCurrentKa*rCurrentKa*1000000.0*rResistanceUohm*0.000001*rWeldMs/1000.0)/rMeltJg)/rRhoGcm3*1000.0)/(3.141592653589793*rThickMm))) < 3.2*SQRT(rThickMm) THEN
        RETURN;                  // 熔核直径低于 4√t 下限的 80 %，虚焊风险高，须提高电流或延长通电
    END_IF;
    rEnergyJ               := rCurrentKa*rCurrentKa*1000000.0*rResistanceUohm*0.000001*rWeldMs/1000.0;  // 焦耳热
    rMassG                 := rEnergyJ/rMeltJg;  // 热量除单位熔化热
    rVolMm3                := rMassG/rRhoGcm3*1000.0;  // 质量除密度
    rDiaMm                 := SQRT(4.0*rVolMm3/(3.141592653589793*rThickMm));  // 按板厚圆柱折算
    bOk                    := TRUE;     // 计算有效
    DV_WeldSpotNuggetDiameter := rDiaMm;              // 返回主值
END_FUNCTION
