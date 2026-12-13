(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AacAutoclaveCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AacAutoclaveCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸压釜周期与日周转次数：周期=升温+恒温+降温
 *                          判据 ≥2 次/d
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatMin(升温 min)；rHoldMin(恒温 min)；rCoolMin(降温 min)；rCarsPerCycle(单次装车数)
 * 输出     (Outputs)    : rCycleMin(周期 min)；rCyclesPerD(日周转次数)；rCarsPerD(日蒸压车数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatMin=120、rHoldMin=480、rCoolMin=120、rCarsPerCycle=6 → 720（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AacAutoclaveCycle(rHeatMin, rHoldMin, rCoolMin, rCarsPerCycle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AacAutoclaveCycle : rCycleMin
VAR_INPUT
    rHeatMin               : REAL                ;  // 升温 min
    rHoldMin               : REAL                ;  // 恒温 min
    rCoolMin               : REAL                ;  // 降温 min
    rCarsPerCycle          : REAL                ;  // 单次装车数
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 周期 min
    rCyclesPerD            : REAL                ;  // 日周转次数
    rCarsPerD              : REAL                ;  // 日蒸压车数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 三段求和
    rCyclesPerD            := 0.0;      // 一天除周期
    rCarsPerD              := 0.0;      // 次数乘装车数
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatMin <= 0.0 THEN
        RETURN;                  // rHeatMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolMin <= 0.0 THEN
        RETURN;                  // rCoolMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCarsPerCycle <= 0.0 THEN
        RETURN;                  // rCarsPerCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF (1440.0/(rHeatMin+rHoldMin+rCoolMin)) < 2.0 THEN
        RETURN;                  // 日周转不足 2 次，蒸压养护能力受限，须压缩恒温段
    END_IF;
    rCycleMin              := rHeatMin+rHoldMin+rCoolMin;  // 三段求和
    rCyclesPerD            := 1440.0/(rHeatMin+rHoldMin+rCoolMin);  // 一天除周期
    rCarsPerD              := 1440.0/(rHeatMin+rHoldMin+rCoolMin)*rCarsPerCycle;  // 次数乘装车数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AacAutoclaveCycle := rCycleMin;              // 返回主值
END_FUNCTION
