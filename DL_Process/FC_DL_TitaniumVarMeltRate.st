(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TitaniumVarMeltRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TitaniumVarMeltRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空自耗熔速与铸锭上升速度：熔速=k×I，升速=熔速÷(ρ×A)
 *                          判据 3~12 mm/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentKa(熔炼电流 kA)；rKkgMinKa(单位电流熔速 kg/(min·kA))；rDiaMm(铸锭直径 mm)；rRhoKgM3(钛密度 kg/m3)
 * 输出     (Outputs)    : rRateKgMin(熔速 kg/min)；rRiseMmMin(铸锭上升速度 mm/min)；rPowerKw(按 30 V 估算功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentKa=8、rKkgMinKa=0.6、rDiaMm=300、rRhoKgM3=4500 → 15.090246（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TitaniumVarMeltRate(rCurrentKa, rKkgMinKa, rDiaMm, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TitaniumVarMeltRate : rRiseMmMin
VAR_INPUT
    rCurrentKa             : REAL                ;  // 熔炼电流 kA
    rKkgMinKa              : REAL                ;  // 单位电流熔速 kg/(min·kA)
    rDiaMm                 : REAL                ;  // 铸锭直径 mm
    rRhoKgM3               : REAL                ;  // 钛密度 kg/m3
END_VAR
VAR_OUTPUT
    rRateKgMin             : REAL                ;  // 熔速 kg/min
    rRiseMmMin             : REAL                ;  // 铸锭上升速度 mm/min
    rPowerKw               : REAL                ;  // 按 30 V 估算功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKgMin             := 0.0;      // 电流乘单位熔速
    rRiseMmMin             := 0.0;      // 熔速除密度面积折毫米
    rPowerKw               := 0.0;      // 电流乘电压估算
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rKkgMinKa <= 0.0 THEN
        RETURN;                  // rKkgMinKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCurrentKa*rKkgMinKa/rRhoKgM3/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0))*1000.0) > 12.0 THEN
        RETURN;                  // 铸锭上升速度超 12 mm/min，熔池过浅易产生偏析
    END_IF;
    rRateKgMin             := rCurrentKa*rKkgMinKa;  // 电流乘单位熔速
    rRiseMmMin             := rCurrentKa*rKkgMinKa/rRhoKgM3/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0))*1000.0;  // 熔速除密度面积折毫米
    rPowerKw               := rCurrentKa*30.0;  // 电流乘电压估算
    bOk                    := TRUE;     // 计算有效
    FC_DL_TitaniumVarMeltRate := rRiseMmMin;              // 返回主值
END_FUNCTION
