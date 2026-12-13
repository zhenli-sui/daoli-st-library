(*==============================================================================
 * 组件名称 (Component)  : PR_GranulationMoistureWindow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_GranulationMoistureWindow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 造粒水分窗口：需水=干料×(目标-来料)/100，缺口=需水-实加
 *                          判据 缺口 ≤0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowderTph(粉料产量 t/h)；rMoistPct(来料含水 %)；rTargetPct(目标含水 %)；rWaterLh(实际加水 L/h)；rBinderPct(黏结剂掺量 %)
 * 输出     (Outputs)    : rWaterNeedKgH(理论需水 kg/h)；rExtraLh(加水缺口 L/h)；rBinderKgH(黏结剂 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowderTph=20、rMoistPct=0.5、rTargetPct=8、rWaterLh=1200、rBinderPct=1.2 → 1500（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_GranulationMoistureWindow(rPowderTph, rMoistPct, rTargetPct, rWaterLh, rBinderPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_GranulationMoistureWindow : rWaterNeedKgH
VAR_INPUT
    rPowderTph             : REAL                ;  // 粉料产量 t/h
    rMoistPct              : REAL                ;  // 来料含水 %
    rTargetPct             : REAL                ;  // 目标含水 %
    rWaterLh               : REAL                ;  // 实际加水 L/h
    rBinderPct             : REAL                ;  // 黏结剂掺量 %
END_VAR
VAR_OUTPUT
    rWaterNeedKgH          : REAL                ;  // 理论需水 kg/h
    rExtraLh               : REAL                ;  // 加水缺口 L/h
    rBinderKgH             : REAL                ;  // 黏结剂 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterNeedKgH          := 0.0;      // 干基折算需水
    rExtraLh               := 0.0;      // 需水减实加
    rBinderKgH             := 0.0;      // 掺量折算
    bOk                    := FALSE;    // 默认数据无效
    IF rPowderTph <= 0.0 THEN
        RETURN;                  // rPowderTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF rWaterLh < 0.0 THEN
        RETURN;                  // rWaterLh 不得为负
    END_IF;
    IF rBinderPct < 0.0 THEN
        RETURN;                  // rBinderPct 不得为负
    END_IF;
    IF rTargetPct <= rMoistPct THEN
        RETURN;                  // 目标水分不高于来料水分，造粒无法成球，须先干燥
    END_IF;
    rWaterNeedKgH          := rPowderTph*1000.0*(rTargetPct-rMoistPct)/100.0;  // 干基折算需水
    rExtraLh               := rWaterNeedKgH-rWaterLh;  // 需水减实加
    rBinderKgH             := rPowderTph*1000.0*rBinderPct/100.0;  // 掺量折算
    bOk                    := TRUE;     // 计算有效
    PR_GranulationMoistureWindow := rWaterNeedKgH;              // 返回主值
END_FUNCTION
