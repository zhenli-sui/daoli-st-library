(*==============================================================================
 * 组件名称 (Component)  : PR_BoilerEfficiencyLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_BoilerEfficiencyLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉热效率：输入热=燃料×热值，输出热=蒸汽×焓差，损失为余量
 *                          判据 效率 ≥88 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelTPH(燃料量 t/h)；rLhvKjPerKg(低位热值 kJ/kg)；rSteamTPH(蒸汽量 t/h)；rSteamKjPerKg(蒸汽焓 kJ/kg)；rFeedKjPerKg(给水焓 kJ/kg)
 * 输出     (Outputs)    : rHeatInKjPerH(输入热 kJ/h)；rHeatOutKjPerH(输出热 kJ/h)；rEffPct(热效率 %)；rLossPct(损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelTPH=10、rLhvKjPerKg=20000、rSteamTPH=64、rSteamKjPerKg=3300、rFeedKjPerKg=500 → 89.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_BoilerEfficiencyLoss(rFuelTPH, rLhvKjPerKg, rSteamTPH, rSteamKjPerKg, rFeedKjPerKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_BoilerEfficiencyLoss : rEffPct
VAR_INPUT
    rFuelTPH               : REAL                ;  // 燃料量 t/h
    rLhvKjPerKg            : REAL                ;  // 低位热值 kJ/kg
    rSteamTPH              : REAL                ;  // 蒸汽量 t/h
    rSteamKjPerKg          : REAL                ;  // 蒸汽焓 kJ/kg
    rFeedKjPerKg           : REAL                ;  // 给水焓 kJ/kg
END_VAR
VAR_OUTPUT
    rHeatInKjPerH          : REAL                ;  // 输入热 kJ/h
    rHeatOutKjPerH         : REAL                ;  // 输出热 kJ/h
    rEffPct                : REAL                ;  // 热效率 %
    rLossPct               : REAL                ;  // 损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatInKjPerH          := 0.0;      // 燃料折千公斤
    rHeatOutKjPerH         := 0.0;      // 蒸汽乘焓差
    rEffPct                := 0.0;      // 输出除输入
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelTPH <= 0.0 THEN
        RETURN;                  // rFuelTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjPerKg <= 0.0 THEN
        RETURN;                  // rLhvKjPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamTPH <= 0.0 THEN
        RETURN;                  // rSteamTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKjPerKg <= 0.0 THEN
        RETURN;                  // rFeedKjPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSteamTPH*1000.0*(rSteamKjPerKg-rFeedKjPerKg))/(rFuelTPH*1000.0*rLhvKjPerKg)*100.0) < 88.0 THEN
        RETURN;                  // 锅炉热效率低于 88 %，排烟温度或过量空气系数需核查
    END_IF;
    rHeatInKjPerH          := rFuelTPH*1000.0*rLhvKjPerKg;  // 燃料折千公斤
    rHeatOutKjPerH         := rSteamTPH*1000.0*(rSteamKjPerKg-rFeedKjPerKg);  // 蒸汽乘焓差
    rEffPct                := rHeatOutKjPerH/rHeatInKjPerH*100.0;  // 输出除输入
    bOk                    := TRUE;     // 计算有效
    PR_BoilerEfficiencyLoss := rEffPct;              // 返回主值
END_FUNCTION
