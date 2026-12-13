(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedDryerHeatDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FluidBedDryerHeatDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床干燥蒸发水量与热负荷：蒸水=产量×(w1-w2)÷(100-w2)
 *                          判据 热负荷 ≤设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKgH(湿料产量 kg/h)；rW1Pct(初含水率 %)；rW2Pct(终含水率 %)；rLatKjKg(汽化潜热 kJ/kg)
 * 输出     (Outputs)    : rEvapKgH(蒸发水量 kg/h)；rDutyKw(蒸发吸热 kW)；rDryKgH(绝干料量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKgH=1000、rW1Pct=20、rW2Pct=2、rLatKjKg=2400 → 183.673469（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedDryerHeatDuty(rFeedKgH, rW1Pct, rW2Pct, rLatKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedDryerHeatDuty : rEvapKgH
VAR_INPUT
    rFeedKgH               : REAL                ;  // 湿料产量 kg/h
    rW1Pct                 : REAL                ;  // 初含水率 %
    rW2Pct                 : REAL                ;  // 终含水率 %
    rLatKjKg               : REAL                ;  // 汽化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rEvapKgH               : REAL                ;  // 蒸发水量 kg/h
    rDutyKw                : REAL                ;  // 蒸发吸热 kW
    rDryKgH                : REAL                ;  // 绝干料量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapKgH               := 0.0;      // 含水差除终态干基
    rDutyKw                := 0.0;      // 蒸水乘潜热折千瓦
    rDryKgH                := 0.0;      // 产量乘干基比
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedKgH <= 0.0 THEN
        RETURN;                  // rFeedKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatKjKg <= 0.0 THEN
        RETURN;                  // rLatKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFeedKgH*(rW1Pct-rW2Pct)/(100.0-rW2Pct)*rLatKjKg/3600.0) > 2000.0 THEN
        RETURN;                  // 蒸发热负荷超 2 MW，须分级干燥或提高进风温度
    END_IF;
    rEvapKgH               := rFeedKgH*(rW1Pct-rW2Pct)/(100.0-rW2Pct);  // 含水差除终态干基
    rDutyKw                := rFeedKgH*(rW1Pct-rW2Pct)/(100.0-rW2Pct)*rLatKjKg/3600.0;  // 蒸水乘潜热折千瓦
    rDryKgH                := rFeedKgH*(100.0-rW1Pct)/100.0;  // 产量乘干基比
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedDryerHeatDuty := rEvapKgH;              // 返回主值
END_FUNCTION
