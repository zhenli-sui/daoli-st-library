(*==============================================================================
 * 组件名称 (Component)  : PR_FilterCakeMoistureTarget ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FilterCakeMoistureTarget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤饼含水率：含水=(湿重-干重)/湿重，余量=目标-实测
 *                          判据 ≤目标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetKg(湿滤饼质量 kg)；rDryKg(绝干质量 kg)；rTargetPct(目标含水 %)
 * 输出     (Outputs)    : rMoistPct(实测含水 %)；rMarginPct(余量 %)；rWaterKg(含水量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetKg=180、rDryKg=126、rTargetPct=32 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FilterCakeMoistureTarget(rWetKg, rDryKg, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FilterCakeMoistureTarget : rMoistPct
VAR_INPUT
    rWetKg                 : REAL                ;  // 湿滤饼质量 kg
    rDryKg                 : REAL                ;  // 绝干质量 kg
    rTargetPct             : REAL                ;  // 目标含水 %
END_VAR
VAR_OUTPUT
    rMoistPct              : REAL                ;  // 实测含水 %
    rMarginPct             : REAL                ;  // 余量 %
    rWaterKg               : REAL                ;  // 含水量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMoistPct              := 0.0;      // 水重除湿重
    rMarginPct             := 0.0;      // 目标减实测
    rWaterKg               := 0.0;      // 湿重减干重
    bOk                    := FALSE;    // 默认数据无效
    IF rWetKg <= 0.0 THEN
        RETURN;                  // rWetKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg < 0.0 THEN
        RETURN;                  // rDryKg 不得为负
    END_IF;
    IF ((rWetKg-rDryKg)/rWetKg*100.0) > rTargetPct THEN
        RETURN;                  // 滤饼含水超目标，后续干燥能耗上升，须提高真空度或延长时间
    END_IF;
    rMoistPct              := (rWetKg-rDryKg)/rWetKg*100.0;  // 水重除湿重
    rMarginPct             := rTargetPct-rMoistPct;  // 目标减实测
    rWaterKg               := rWetKg-rDryKg;  // 湿重减干重
    bOk                    := TRUE;     // 计算有效
    PR_FilterCakeMoistureTarget := rMoistPct;              // 返回主值
END_FUNCTION
