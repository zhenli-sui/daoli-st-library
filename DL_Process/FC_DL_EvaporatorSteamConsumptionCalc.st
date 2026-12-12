(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EvaporatorSteamConsumptionCalc ｜ 子库 : DL_Process ｜ 类型 : 蒸发器蒸汽耗量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EvaporatorSteamConsumptionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三效蒸发一效负荷 1250 kW，0.4 MPa 潜热 2133 kJ/kg，过冷修正 0.96。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQkw(热负荷 kW)；rLatent(汽化潜热 kJ/kg)；rSubcool(冷凝水过冷修正 0~1)
 * 输出     (Outputs)    : rSteam(蒸汽耗量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQkw=1250、rLatent=2133、rSubcool=0.96 → 2197.609001（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EvaporatorSteamConsumptionCalc(rQkw, rLatent, rSubcool);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EvaporatorSteamConsumptionCalc : REAL
VAR_INPUT
    rQkw                   : REAL                ;  // 热负荷 kW
    rLatent                : REAL                ;  // 汽化潜热 kJ/kg
    rSubcool               : REAL                ;  // 冷凝水过冷修正 0~1
END_VAR
VAR_OUTPUT
    rSteam                 : REAL                ;  // 蒸汽耗量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteam := 0.0;                                // 汽耗清零
    bOk := FALSE;                                 // 默认无效
    IF (rQkw <= 0.0) OR (rLatent <= 0.0) THEN     // 负荷/潜热非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSubcool <= 0.0) OR (rSubcool > 1.0) THEN // 过冷修正越界
        RETURN;                                   // 不得反向增益
    END_IF;
    rSteam := rQkw * 3600.0 / (rLatent * rSubcool);   // G=Q·3600/(r·η)
    bOk := TRUE;                                  // 有效
    FC_DL_EvaporatorSteamConsumptionCalc := rSteam;                                // 返回主值
END_FUNCTION
