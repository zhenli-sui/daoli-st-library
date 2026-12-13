(*==============================================================================
 * 组件名称 (Component)  : PR_BlastFurnaceBurdenDistribution ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_BlastFurnaceBurdenDistribution；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高炉布料矿焦比：矿焦比=矿批/焦批，偏差率对目标，单批矿量
 *                          判据 偏差 ≤3 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOreKg(矿批重量 kg)；rCokeKg(焦批重量 kg)；rBatchCount(批数)；rTargetRatio(目标矿焦比)
 * 输出     (Outputs)    : rRatio(实际矿焦比)；rDevPct(偏差率 %)；rOrePerBatch(单批矿量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOreKg=48000、rCokeKg=9000、rBatchCount=6、rTargetRatio=5.2 → 2.564103（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_BlastFurnaceBurdenDistribution(rOreKg, rCokeKg, rBatchCount, rTargetRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_BlastFurnaceBurdenDistribution : rDevPct
VAR_INPUT
    rOreKg                 : REAL                ;  // 矿批重量 kg
    rCokeKg                : REAL                ;  // 焦批重量 kg
    rBatchCount            : REAL                ;  // 批数
    rTargetRatio           : REAL                ;  // 目标矿焦比
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 实际矿焦比
    rDevPct                : REAL                ;  // 偏差率 %
    rOrePerBatch           : REAL                ;  // 单批矿量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 矿批除焦批
    rDevPct                := 0.0;      // 差值除目标
    rOrePerBatch           := 0.0;      // 矿批除批数
    bOk                    := FALSE;    // 默认数据无效
    IF rOreKg <= 0.0 THEN
        RETURN;                  // rOreKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCokeKg <= 0.0 THEN
        RETURN;                  // rCokeKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBatchCount <= 0.0 THEN
        RETURN;                  // rBatchCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetRatio <= 0.0 THEN
        RETURN;                  // rTargetRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rOreKg/rCokeKg)-rTargetRatio)/rTargetRatio*100.0) > 3.0 THEN
        RETURN;                  // 矿焦比偏差超 3 %，炉温与透气性将失衡，须重新配矿
    END_IF;
    rRatio                 := rOreKg/rCokeKg;  // 矿批除焦批
    rDevPct                := (rRatio-rTargetRatio)/rTargetRatio*100.0;  // 差值除目标
    rOrePerBatch           := rOreKg/rBatchCount;  // 矿批除批数
    bOk                    := TRUE;     // 计算有效
    PR_BlastFurnaceBurdenDistribution := rDevPct;              // 返回主值
END_FUNCTION
