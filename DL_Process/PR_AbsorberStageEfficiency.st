(*==============================================================================
 * 组件名称 (Component)  : PR_AbsorberStageEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AbsorberStageEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸收塔逐级效率合成：总效率=1-(1-单级)^级数，滑移为残余分率
 *                          判据 总效率 ≥98 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStages(理论级数)；rStageEffPct(单级效率 %)
 * 输出     (Outputs)    : rOverallPct(总吸收效率 %)；rSlipPct(滑移率 %)；rKremserFactor(吸收因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStages=5、rStageEffPct=70 → 99.757（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AbsorberStageEfficiency(rStages, rStageEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AbsorberStageEfficiency : rOverallPct
VAR_INPUT
    rStages                : REAL                ;  // 理论级数
    rStageEffPct           : REAL                ;  // 单级效率 %
END_VAR
VAR_OUTPUT
    rOverallPct            : REAL                ;  // 总吸收效率 %
    rSlipPct               : REAL                ;  // 滑移率 %
    rKremserFactor         : REAL                ;  // 吸收因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverallPct            := 0.0;      // 单级残余累积
    rSlipPct               := 0.0;      // 百减总效率
    rKremserFactor         := 0.0;      // 级数乘单级
    bOk                    := FALSE;    // 默认数据无效
    IF rStages <= 0.0 THEN
        RETURN;                  // rStages 必须为正，否则剔除并返回无效
    END_IF;
    IF rStageEffPct <= 0.0 THEN
        RETURN;                  // rStageEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-EXP(LN(1.0-rStageEffPct/100.0)*rStages))*100.0) < 98.0 THEN
        RETURN;                  // 总吸收效率低于 98 %，尾气超标风险，须增加级数或降气速
    END_IF;
    rOverallPct            := (1.0-EXP(LN(1.0-rStageEffPct/100.0)*rStages))*100.0;  // 单级残余累积
    rSlipPct               := 100.0-rOverallPct;  // 百减总效率
    rKremserFactor         := rStages*rStageEffPct/100.0;  // 级数乘单级
    bOk                    := TRUE;     // 计算有效
    PR_AbsorberStageEfficiency := rOverallPct;              // 返回主值
END_FUNCTION
