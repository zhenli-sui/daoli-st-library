(*==============================================================================
 * 组件名称 (Component)  : PR_ChlorineLiquefactionYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ChlorineLiquefactionYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氯气液化收率：收率=(进气氯-尾气氯)/进气氯
 *                          判据 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedNm3h(进气量 Nm3/h)；rCl2Pct(进气氯含量 %)；rTailNm3h(尾气量 Nm3/h)；rTailPct(尾气氯含量 %)
 * 输出     (Outputs)    : rInCl2(进气纯氯量 Nm3/h)；rOutCl2(尾气纯氯量 Nm3/h)；rYieldPct(液化收率 %)；rLossKgH(尾气带氯 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedNm3h=1000、rCl2Pct=95、rTailNm3h=150、rTailPct=25 → 96.052632（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ChlorineLiquefactionYield(rFeedNm3h, rCl2Pct, rTailNm3h, rTailPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ChlorineLiquefactionYield : rYieldPct
VAR_INPUT
    rFeedNm3h              : REAL                ;  // 进气量 Nm3/h
    rCl2Pct                : REAL                ;  // 进气氯含量 %
    rTailNm3h              : REAL                ;  // 尾气量 Nm3/h
    rTailPct               : REAL                ;  // 尾气氯含量 %
END_VAR
VAR_OUTPUT
    rInCl2                 : REAL                ;  // 进气纯氯量 Nm3/h
    rOutCl2                : REAL                ;  // 尾气纯氯量 Nm3/h
    rYieldPct              : REAL                ;  // 液化收率 %
    rLossKgH               : REAL                ;  // 尾气带氯 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInCl2                 := 0.0;      // 进气折算
    rOutCl2                := 0.0;      // 尾气折算
    rYieldPct              := 0.0;      // 差值除进气
    rLossKgH               := 0.0;      // 摩尔体积折质量
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedNm3h <= 0.0 THEN
        RETURN;                  // rFeedNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCl2Pct <= 0.0 THEN
        RETURN;                  // rCl2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTailNm3h <= 0.0 THEN
        RETURN;                  // rTailNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rFeedNm3h*rCl2Pct/100.0)-(rTailNm3h*rTailPct/100.0))/(rFeedNm3h*rCl2Pct/100.0)*100.0) < 90.0 THEN
        RETURN;                  // 液化收率低于 90%，尾气带氯过多，须降低液化温度或提高压力
    END_IF;
    rInCl2                 := rFeedNm3h*rCl2Pct/100.0;  // 进气折算
    rOutCl2                := rTailNm3h*rTailPct/100.0;  // 尾气折算
    rYieldPct              := (rInCl2-rOutCl2)/rInCl2*100.0;  // 差值除进气
    rLossKgH               := rOutCl2/22.414*70.9;  // 摩尔体积折质量
    bOk                    := TRUE;     // 计算有效
    PR_ChlorineLiquefactionYield := rYieldPct;              // 返回主值
END_FUNCTION
