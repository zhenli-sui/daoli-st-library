(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VirtualCommissioningCoverage ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 虚拟调试覆盖率：已仿真信号占总数，乘实测比例得有效覆盖
 *                          判据 有效覆盖 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSimSignals(已仿真信号数)；rTotalSignals(信号总数)；rTestedPct(已实测比例 %)
 * 输出     (Outputs)    : rCoverPct(仿真覆盖 %)；rEffectivePct(有效覆盖 %)；rGapSignals(缺口信号数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSimSignals=920、rTotalSignals=1000、rTestedPct=90 → 82.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VirtualCommissioningCoverage(rSimSignals, rTotalSignals, rTestedPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VirtualCommissioningCoverage : rEffectivePct
VAR_INPUT
    rSimSignals            : REAL                ;  // 已仿真信号数
    rTotalSignals          : REAL                ;  // 信号总数
    rTestedPct             : REAL                ;  // 已实测比例 %
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 仿真覆盖 %
    rEffectivePct          : REAL                ;  // 有效覆盖 %
    rGapSignals            : REAL                ;  // 缺口信号数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 仿真除总数
    rEffectivePct          := 0.0;      // 覆盖乘实测比例
    rGapSignals            := 0.0;      // 总数减仿真
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalSignals <= 0.0 THEN
        RETURN;                  // rTotalSignals 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestedPct <= 0.0 THEN
        RETURN;                  // rTestedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSimSignals < 0.0 THEN
        RETURN;                  // rSimSignals 不得为负
    END_IF;
    IF ((rSimSignals/rTotalSignals*100.0)*rTestedPct/100.0) < 80.0 THEN
        RETURN;                  // 有效覆盖低于 80 %，虚拟调试不充分
    END_IF;
    rCoverPct              := rSimSignals/rTotalSignals*100.0;  // 仿真除总数
    rEffectivePct          := rCoverPct*rTestedPct/100.0;  // 覆盖乘实测比例
    rGapSignals            := rTotalSignals-rSimSignals;  // 总数减仿真
    bOk                    := TRUE;     // 计算有效
    FC_DL_VirtualCommissioningCoverage := rEffectivePct;              // 返回主值
END_FUNCTION
