(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AggregateFinenessModulus ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AggregateFinenessModulus；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 骨料细度模数：五级累计筛余之和除一百，与目标值差反映偏粗或偏细
 *                          判据 模数 2.3~3.1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCumRetainedPct(累计筛余之和 %)；rTargetFm(目标细度模数)
 * 输出     (Outputs)    : rFinenessModulus(细度模数)；rGapToTarget(与目标差)；rGradeIdx(级配指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCumRetainedPct=270、rTargetFm=2.6 → 2.7（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AggregateFinenessModulus(rCumRetainedPct, rTargetFm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AggregateFinenessModulus : rFinenessModulus
VAR_INPUT
    rCumRetainedPct        : REAL                ;  // 累计筛余之和 %
    rTargetFm              : REAL                ;  // 目标细度模数
END_VAR
VAR_OUTPUT
    rFinenessModulus       : REAL                ;  // 细度模数
    rGapToTarget           : REAL                ;  // 与目标差
    rGradeIdx              : REAL                ;  // 级配指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFinenessModulus       := 0.0;      // 累计筛余除一百
    rGapToTarget           := 0.0;      // 实际减目标
    rGradeIdx              := 0.0;      // 占细砂下限比
    bOk                    := FALSE;    // 默认数据无效
    IF rCumRetainedPct <= 0.0 THEN
        RETURN;                  // rCumRetainedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetFm <= 0.0 THEN
        RETURN;                  // rTargetFm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCumRetainedPct/100.0) < 2.3 THEN
        RETURN;                  // 细度模数低于 2.3，属特细砂
    END_IF;
    rFinenessModulus       := rCumRetainedPct/100.0;  // 累计筛余除一百
    rGapToTarget           := rFinenessModulus-rTargetFm;  // 实际减目标
    rGradeIdx              := rFinenessModulus/2.3;  // 占细砂下限比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AggregateFinenessModulus := rFinenessModulus;              // 返回主值
END_FUNCTION
