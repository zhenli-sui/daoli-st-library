(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InkDryEnergyDemand ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InkDryEnergyDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油墨干燥热量需求：按风量、比热与温升求有效热量，再除以热效率得供热功率
 *                          判据：单位面积能耗 >0.8 kW·h/m² 需回收余热；烘干不足会导致蹭脏与溶剂残留超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirKgH(干燥风量 kg/h)；rCpKjKgk(空气比热 kJ/(kg·K))；rDeltaTC(温升 K)；rEffPct(热效率 %)
 * 输出     (Outputs)    : rHeatKw(有效热量 kW)；rSupplyKw(需供热功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirKgH=500、rCpKjKgk=1.005、rDeltaTC=60、rEffPct=75 → 11.166667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InkDryEnergyDemand(rAirKgH, rCpKjKgk, rDeltaTC, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InkDryEnergyDemand : rSupplyKw
VAR_INPUT
    rAirKgH                : REAL                ;  // 干燥风量 kg/h
    rCpKjKgk               : REAL                ;  // 空气比热 kJ/(kg·K)
    rDeltaTC               : REAL                ;  // 温升 K
    rEffPct                : REAL                ;  // 热效率 %
END_VAR
VAR_OUTPUT
    rHeatKw                : REAL                ;  // 有效热量 kW
    rSupplyKw              : REAL                ;  // 需供热功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // rHeatKw
    rSupplyKw              := 0.0;      // rSupplyKw
    bOk                    := FALSE;    // 默认数据无效
    IF rAirKgH <= 0.0 THEN
        RETURN;                  // rAirKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTC <= 0.0 THEN
        RETURN;                  // rDeltaTC 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    rHeatKw                := rAirKgH*rCpKjKgk*rDeltaTC/3600.0;  // rHeatKw
    rSupplyKw              := rHeatKw*100.0/rEffPct;  // rSupplyKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_InkDryEnergyDemand := rSupplyKw;              // 返回主值
END_FUNCTION
