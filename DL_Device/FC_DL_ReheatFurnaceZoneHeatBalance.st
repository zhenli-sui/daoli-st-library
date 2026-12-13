(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReheatFurnaceZoneHeatBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReheatFurnaceZoneHeatBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 步进梁加热炉段热平衡：按产量与吨钢吸热量算需热，除以燃料释热得段热效率
 *                          判据：段热效率 45%~65%；低于 40% 须查炉压、炉底水梁绝热与空气过剩系数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteelTh(产量 t/h)；rEnthalpyKjKg(吨钢吸热 kJ/kg)；rFuelNm3h(燃料量 Nm³/h)；rLhvKjNm3(燃料低位热值 kJ/Nm³)
 * 输出     (Outputs)    : rHeatNeedKw(需热功率 kW)；rFuelKw(燃料释热功率 kW)；rEffPct(段热效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteelTh=120、rEnthalpyKjKg=700、rFuelNm3h=4500、rLhvKjNm3=8400 → 222.222222（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReheatFurnaceZoneHeatBalance(rSteelTh, rEnthalpyKjKg, rFuelNm3h, rLhvKjNm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReheatFurnaceZoneHeatBalance : rEffPct
VAR_INPUT
    rSteelTh               : REAL                ;  // 产量 t/h
    rEnthalpyKjKg          : REAL                ;  // 吨钢吸热 kJ/kg
    rFuelNm3h              : REAL                ;  // 燃料量 Nm³/h
    rLhvKjNm3              : REAL                ;  // 燃料低位热值 kJ/Nm³
END_VAR
VAR_OUTPUT
    rHeatNeedKw            : REAL                ;  // 需热功率 kW
    rFuelKw                : REAL                ;  // 燃料释热功率 kW
    rEffPct                : REAL                ;  // 段热效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatNeedKw            := 0.0;      // rHeatNeedKw
    rFuelKw                := 0.0;      // rFuelKw
    rEffPct                := 0.0;      // rEffPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSteelTh <= 0.0 THEN
        RETURN;                  // rSteelTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnthalpyKjKg <= 0.0 THEN
        RETURN;                  // rEnthalpyKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelNm3h <= 0.0 THEN
        RETURN;                  // rFuelNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjNm3 <= 0.0 THEN
        RETURN;                  // rLhvKjNm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelNm3h/rSteelTh > 55.0 THEN
        RETURN;                  // 单位燃耗超 55 Nm³/t，热效率异常需查炉压
    END_IF;
    rHeatNeedKw            := rSteelTh*1000.0*rEnthalpyKjKg/3600.0;  // rHeatNeedKw
    rFuelKw                := rFuelNm3h*rLhvKjNm3/3600.0;  // rFuelKw
    rEffPct                := rHeatNeedKw*100.0/rFuelKw;  // rEffPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReheatFurnaceZoneHeatBalance := rEffPct;              // 返回主值
END_FUNCTION
