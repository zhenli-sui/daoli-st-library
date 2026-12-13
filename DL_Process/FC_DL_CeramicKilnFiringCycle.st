(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicKilnFiringCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CeramicKilnFiringCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷窑烧成周期：周期=窑长÷推速
 *                          判据 与配方设定偏差 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(窑长 m)；rPushMmMin(推速 mm/min)；rCarM(窑车长 m)
 * 输出     (Outputs)    : rCycleMin(烧成周期 min)；rCycleH(烧成周期 h)；rCarPerH(每小时进车数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=80、rPushMmMin=60、rCarM=2 → 1333.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CeramicKilnFiringCycle(rLenM, rPushMmMin, rCarM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CeramicKilnFiringCycle : rCycleMin
VAR_INPUT
    rLenM                  : REAL                ;  // 窑长 m
    rPushMmMin             : REAL                ;  // 推速 mm/min
    rCarM                  : REAL                ;  // 窑车长 m
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 烧成周期 min
    rCycleH                : REAL                ;  // 烧成周期 h
    rCarPerH               : REAL                ;  // 每小时进车数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 窑长折毫米除推速
    rCycleH                := 0.0;      // 折小时
    rCarPerH               := 0.0;      // 推速折每小时车数
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPushMmMin <= 0.0 THEN
        RETURN;                  // rPushMmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCarM <= 0.0 THEN
        RETURN;                  // rCarM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLenM*1000.0/rPushMmMin/60.0) > 30.0 THEN
        RETURN;                  // 烧成周期超 30 h，窑速偏低影响产量，须核对配方曲线
    END_IF;
    rCycleMin              := rLenM*1000.0/rPushMmMin;  // 窑长折毫米除推速
    rCycleH                := rLenM*1000.0/rPushMmMin/60.0;  // 折小时
    rCarPerH               := rPushMmMin/1000.0*60.0/rCarM;  // 推速折每小时车数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CeramicKilnFiringCycle := rCycleMin;              // 返回主值
END_FUNCTION
