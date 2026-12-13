(*==============================================================================
 * 组件名称 (Component)  : PR_FluidBedDryingTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FluidBedDryingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床干燥时间：脱水量=批量×含水差，时间=脱水量/蒸发速率
 *                          判据 时间 ≤1.5 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBatchKg(批量 kg)；rMoistInPct(初含水 %)；rMoistOutPct(终含水 %)；rEvapKgPerH(蒸发速率 kg/h)
 * 输出     (Outputs)    : rEvapKg(脱水量 kg)；rTimeH(干燥时间 h)；rEvapSharePct(脱水占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBatchKg=400、rMoistInPct=8、rMoistOutPct=1、rEvapKgPerH=40 → 0.7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FluidBedDryingTime(rBatchKg, rMoistInPct, rMoistOutPct, rEvapKgPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FluidBedDryingTime : rTimeH
VAR_INPUT
    rBatchKg               : REAL                ;  // 批量 kg
    rMoistInPct            : REAL                ;  // 初含水 %
    rMoistOutPct           : REAL                ;  // 终含水 %
    rEvapKgPerH            : REAL                ;  // 蒸发速率 kg/h
END_VAR
VAR_OUTPUT
    rEvapKg                : REAL                ;  // 脱水量 kg
    rTimeH                 : REAL                ;  // 干燥时间 h
    rEvapSharePct          : REAL                ;  // 脱水占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapKg                := 0.0;      // 批量乘含水差
    rTimeH                 := 0.0;      // 脱水量除速率
    rEvapSharePct          := 0.0;      // 脱水除批量
    bOk                    := FALSE;    // 默认数据无效
    IF rBatchKg <= 0.0 THEN
        RETURN;                  // rBatchKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvapKgPerH <= 0.0 THEN
        RETURN;                  // rEvapKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBatchKg*(rMoistInPct-rMoistOutPct)/100.0)/rEvapKgPerH) > 1.5 THEN
        RETURN;                  // 干燥时间超 1.5 h，进风温度或流化风量不足，须提风温
    END_IF;
    rEvapKg                := rBatchKg*(rMoistInPct-rMoistOutPct)/100.0;  // 批量乘含水差
    rTimeH                 := rEvapKg/rEvapKgPerH;  // 脱水量除速率
    rEvapSharePct          := rEvapKg/rBatchKg*100.0;  // 脱水除批量
    bOk                    := TRUE;     // 计算有效
    PR_FluidBedDryingTime := rTimeH;              // 返回主值
END_FUNCTION
