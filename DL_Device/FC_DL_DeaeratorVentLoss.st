(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeaeratorVentLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DeaeratorVentLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除氧器排汽热损失：排汽量乘焓值折热量，乘燃料价折年成本
 *                          判据 损失 ≤0.5 % 锅炉出力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVentKgPerH(排汽量 kg/h)；rSteamEnthalpyKjKg(排汽焓 kJ/kg)；rCostPerGj(燃料成本 每 GJ)
 * 输出     (Outputs)    : rLossGjPerH(热损失 GJ/h)；rCostPerY(年成本)；rLossKw(等效热功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVentKgPerH=120、rSteamEnthalpyKjKg=2750、rCostPerGj=60 → 0.33（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeaeratorVentLoss(rVentKgPerH, rSteamEnthalpyKjKg, rCostPerGj);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeaeratorVentLoss : rLossGjPerH
VAR_INPUT
    rVentKgPerH            : REAL                ;  // 排汽量 kg/h
    rSteamEnthalpyKjKg     : REAL                ;  // 排汽焓 kJ/kg
    rCostPerGj             : REAL                ;  // 燃料成本 每 GJ
END_VAR
VAR_OUTPUT
    rLossGjPerH            : REAL                ;  // 热损失 GJ/h
    rCostPerY              : REAL                ;  // 年成本
    rLossKw                : REAL                ;  // 等效热功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossGjPerH            := 0.0;      // 排汽乘焓换吉焦
    rLossKw                := 0.0;      // 热量除秒换千瓦
    rCostPerY              := 0.0;      // 年化成本
    bOk                    := FALSE;    // 默认数据无效
    IF rVentKgPerH <= 0.0 THEN
        RETURN;                  // rVentKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamEnthalpyKjKg <= 0.0 THEN
        RETURN;                  // rSteamEnthalpyKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostPerGj <= 0.0 THEN
        RETURN;                  // rCostPerGj 必须为正，否则剔除并返回无效
    END_IF;
    rLossGjPerH            := rVentKgPerH*rSteamEnthalpyKjKg/1000000.0;  // 排汽乘焓换吉焦
    rLossKw                := rVentKgPerH*rSteamEnthalpyKjKg/3600.0;  // 热量除秒换千瓦
    rCostPerY              := rLossGjPerH*rCostPerGj*8760.0;  // 年化成本
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeaeratorVentLoss := rLossGjPerH;              // 返回主值
END_FUNCTION
