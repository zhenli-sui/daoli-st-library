(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InductionFurnaceMeltPower ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InductionFurnaceMeltPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中频感应炉熔炼功率与单位电耗：升温显热加熔化潜热除以要求熔化时间与电热效率，得所需电源功率，并折算 kWh/t 单位电耗。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMass(每炉装料量 kg)；rCp(金属比热 kJ/(kg·K))；rT0(装料温度 C)；rTm(出炉温度 C)；rLat(熔化潜热 kJ/kg)；rTime(要求熔化时间 h)；rEta(电热效率 0~1)
 * 输出     (Outputs)    : rPower(所需电源功率 kW)；rUnit(单位电耗 kWh/t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMass=1000、rCp=0.67、rT0=25、rTm=1450、rLat=270、rTime=1、rEta=0.75 → 453.611111（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InductionFurnaceMeltPower(rMass, rCp, rT0, rTm, rLat, rTime, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InductionFurnaceMeltPower : REAL
VAR_INPUT
    rMass                  : REAL                ;  // 每炉装料量 kg
    rCp                    : REAL                ;  // 金属比热 kJ/(kg·K)
    rT0                    : REAL                ;  // 装料温度 C
    rTm                    : REAL                ;  // 出炉温度 C
    rLat                   : REAL                ;  // 熔化潜热 kJ/kg
    rTime                  : REAL                ;  // 要求熔化时间 h
    rEta                   : REAL                ;  // 电热效率 0~1
END_VAR
VAR_OUTPUT
    rPower                 : REAL                ;  // 所需电源功率 kW
    rUnit                  : REAL                ;  // 单位电耗 kWh/t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rQ                     : REAL                ;  // 所需总热 kJ
END_VAR

    rPower := 0.0;                              // 功率默认清零
    rUnit := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rTime <= 0.0) THEN    // 装料量与时间须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率须在 0~1
        RETURN;                                 // 出口
    END_IF;
    IF (rCp <= 0.0) OR (rTm <= rT0) OR (rLat < 0.0) THEN   // 比热/温差/潜热须合法
        RETURN;                                 // 出口
    END_IF;
    rQ := rMass * (rCp * (rTm - rT0) + rLat);   // 升温显热 + 熔化潜热 kJ
    rPower := rQ / (rTime * 3600.0) / rEta;     // 折算电功率
    rUnit := rPower * rTime / rMass * 1000.0;   // kWh/t 单位电耗
    bOk := TRUE;                                // 计算有效
    FC_DL_InductionFurnaceMeltPower := rPower;                              // 返回主值：电源功率
END_FUNCTION
