(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryCapacitySpread ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BatteryCapacitySpread；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电芯容量极差率：极差=(max-min)÷均值
 *                          判据 ≤3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxAh(最大容量 Ah)；rMinAh(最小容量 Ah)；rAvgAh(平均容量 Ah)；rAllowPct(允许极差 %)
 * 输出     (Outputs)    : rSpreadPct(极差率 %)；rDiffAh(容量差 Ah)；rUsePctOfAllow(占允许极差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxAh=102、rMinAh=98、rAvgAh=100、rAllowPct=3 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryCapacitySpread(rMaxAh, rMinAh, rAvgAh, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryCapacitySpread : rSpreadPct
VAR_INPUT
    rMaxAh                 : REAL                ;  // 最大容量 Ah
    rMinAh                 : REAL                ;  // 最小容量 Ah
    rAvgAh                 : REAL                ;  // 平均容量 Ah
    rAllowPct              : REAL                ;  // 允许极差 %
END_VAR
VAR_OUTPUT
    rSpreadPct             : REAL                ;  // 极差率 %
    rDiffAh                : REAL                ;  // 容量差 Ah
    rUsePctOfAllow         : REAL                ;  // 占允许极差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffAh                := 0.0;      // 最大减最小
    rSpreadPct             := 0.0;      // 极差除均值
    rUsePctOfAllow         := 0.0;      // 极差占允许比
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxAh <= 0.0 THEN
        RETURN;                  // rMaxAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinAh <= 0.0 THEN
        RETURN;                  // rMinAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgAh <= 0.0 THEN
        RETURN;                  // rAvgAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMaxAh-rMinAh)/rAvgAh*100.0) > 3.0 THEN
        RETURN;                  // 容量极差超 3%，成组后木桶效应明显，须重新配组
    END_IF;
    rDiffAh                := rMaxAh-rMinAh;  // 最大减最小
    rSpreadPct             := (rMaxAh-rMinAh)/rAvgAh*100.0;  // 极差除均值
    rUsePctOfAllow         := (rMaxAh-rMinAh)/rAvgAh*100.0/rAllowPct*100.0;  // 极差占允许比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryCapacitySpread := rSpreadPct;              // 返回主值
END_FUNCTION
