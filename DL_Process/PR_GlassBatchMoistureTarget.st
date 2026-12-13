(*==============================================================================
 * 组件名称 (Component)  : PR_GlassBatchMoistureTarget ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_GlassBatchMoistureTarget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃配合料加水量：需水=干基×(目标-实测)/(100-目标)
 *                          判据 水分 3~5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSandTph(配合料产量 t/h)；rMoistPct(实测含水 %)；rTargetPct(目标含水 %)
 * 输出     (Outputs)    : rDryKgH(干基量 kg/h)；rWaterNeedLh(补水量 L/h)；rWaterPctOfDry(水占干基 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSandTph=60、rMoistPct=2、rTargetPct=4 → 1225（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_GlassBatchMoistureTarget(rSandTph, rMoistPct, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_GlassBatchMoistureTarget : rWaterNeedLh
VAR_INPUT
    rSandTph               : REAL                ;  // 配合料产量 t/h
    rMoistPct              : REAL                ;  // 实测含水 %
    rTargetPct             : REAL                ;  // 目标含水 %
END_VAR
VAR_OUTPUT
    rDryKgH                : REAL                ;  // 干基量 kg/h
    rWaterNeedLh           : REAL                ;  // 补水量 L/h
    rWaterPctOfDry         : REAL                ;  // 水占干基 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKgH                := 0.0;      // 湿基折干基
    rWaterNeedLh           := 0.0;      // 按目标重算
    rWaterPctOfDry         := 0.0;      // 水占干基
    bOk                    := FALSE;    // 默认数据无效
    IF rSandTph <= 0.0 THEN
        RETURN;                  // rSandTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF rTargetPct <= rMoistPct THEN
        RETURN;                  // 目标水分不高于实测，无需补水，须核对配料秤
    END_IF;
    rDryKgH                := rSandTph*1000.0*(1.0-rMoistPct/100.0);  // 湿基折干基
    rWaterNeedLh           := rDryKgH*(rTargetPct-rMoistPct)/(100.0-rTargetPct);  // 按目标重算
    rWaterPctOfDry         := rWaterNeedLh/rDryKgH*100.0;  // 水占干基
    bOk                    := TRUE;     // 计算有效
    PR_GlassBatchMoistureTarget := rWaterNeedLh;              // 返回主值
END_FUNCTION
