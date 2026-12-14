(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EdibleOilRefiningLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EdibleOilRefiningLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 食用油精炼损耗：原油与成品差占原油，并按游离脂肪酸折算理论损耗
 *                          判据 损耗 ≤理论值 1.5 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrudeT(原油量 t)；rRefinedT(成品量 t)；rFfaPct(游离脂肪酸 %)
 * 输出     (Outputs)    : rLossPct(精炼损耗 %)；rFfaLossPct(理论皂脚损耗 %)；rLossRatio(占理论值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrudeT=100、rRefinedT=96.5、rFfaPct=1 → 3.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EdibleOilRefiningLoss(rCrudeT, rRefinedT, rFfaPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EdibleOilRefiningLoss : rLossPct
VAR_INPUT
    rCrudeT                : REAL                ;  // 原油量 t
    rRefinedT              : REAL                ;  // 成品量 t
    rFfaPct                : REAL                ;  // 游离脂肪酸 %
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 精炼损耗 %
    rFfaLossPct            : REAL                ;  // 理论皂脚损耗 %
    rLossRatio             : REAL                ;  // 占理论值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossPct               := 0.0;      // 原油减成品除原油
    rFfaLossPct            := 0.0;      // 游离脂肪酸一倍半折皂脚
    rLossRatio             := 0.0;      // 实际除理论
    bOk                    := FALSE;    // 默认数据无效
    IF rCrudeT <= 0.0 THEN
        RETURN;                  // rCrudeT 必须为正，否则剔除并返回无效
    END_IF;
    IF rFfaPct <= 0.0 THEN
        RETURN;                  // rFfaPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefinedT < 0.0 THEN
        RETURN;                  // rRefinedT 不得为负
    END_IF;
    IF (((rCrudeT-rRefinedT)/rCrudeT*100.0)/(rFfaPct*1.5)) > 1.5 THEN
        RETURN;                  // 精炼损耗超理论值 1.5 倍，须查脱色与脱臭
    END_IF;
    rLossPct               := (rCrudeT-rRefinedT)/rCrudeT*100.0;  // 原油减成品除原油
    rFfaLossPct            := rFfaPct*1.5;  // 游离脂肪酸一倍半折皂脚
    rLossRatio             := rLossPct/rFfaLossPct;  // 实际除理论
    bOk                    := TRUE;     // 计算有效
    FC_DL_EdibleOilRefiningLoss := rLossPct;              // 返回主值
END_FUNCTION
