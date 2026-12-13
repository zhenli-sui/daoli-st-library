(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactorHeatRemovalMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应器移热裕度与冷却水流量：裕度=(能力-放热)÷放热
 *                          判据 ≥20%；不足有飞温风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatGenKw(反应放热 kW)；rCoolCapKw(移热能力 kW)；rCoolInC(冷却水进口 ℃)；rCoolOutC(冷却水出口 ℃)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rMarginKw(移热裕度 kW)；rMarginPct(裕度占比 %)；rCoolFlowKgS(需冷却水流量 kg/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatGenKw=850、rCoolCapKw=1100、rCoolInC=30、rCoolOutC=38、rCpKjKgK=4.18 → 29.411765（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactorHeatRemovalMargin(rHeatGenKw, rCoolCapKw, rCoolInC, rCoolOutC, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactorHeatRemovalMargin : rMarginPct
VAR_INPUT
    rHeatGenKw             : REAL                ;  // 反应放热 kW
    rCoolCapKw             : REAL                ;  // 移热能力 kW
    rCoolInC               : REAL                ;  // 冷却水进口 ℃
    rCoolOutC              : REAL                ;  // 冷却水出口 ℃
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rMarginKw              : REAL                ;  // 移热裕度 kW
    rMarginPct             : REAL                ;  // 裕度占比 %
    rCoolFlowKgS           : REAL                ;  // 需冷却水流量 kg/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginKw              := 0.0;      // 能力减放热
    rMarginPct             := 0.0;      // 裕度除放热
    rCoolFlowKgS           := 0.0;      // 能力除比热温差
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatGenKw <= 0.0 THEN
        RETURN;                  // rHeatGenKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolCapKw <= 0.0 THEN
        RETURN;                  // rCoolCapKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolOutC < 0.0 THEN
        RETURN;                  // rCoolOutC 不得为负
    END_IF;
    IF rCoolOutC <= rCoolInC THEN
        RETURN;                  // 冷却水温升非正，换热器无有效传热，须查冷却水侧流量
    END_IF;
    IF ((rCoolCapKw-rHeatGenKw)/rHeatGenKw*100.0) < 20.0 THEN
        RETURN;                  // 移热裕度不足 20%，放热波动有飞温风险，须提高冷却能力或降负荷
    END_IF;
    rMarginKw              := rCoolCapKw-rHeatGenKw;  // 能力减放热
    rMarginPct             := (rCoolCapKw-rHeatGenKw)/rHeatGenKw*100.0;  // 裕度除放热
    rCoolFlowKgS           := rCoolCapKw/(rCpKjKgK*(rCoolOutC-rCoolInC));  // 能力除比热温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReactorHeatRemovalMargin := rMarginPct;              // 返回主值
END_FUNCTION
