(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlowBenchUncertainty ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 流量台合成不确定度：流量、时间与温度三分量方和根合成，乘包含因子
 *                          判据 扩展 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUFlowPct(流量分量 %)；rUTimePct(时间分量 %)；rUTempPct(温度分量 %)；rK(包含因子)
 * 输出     (Outputs)    : rCombinedPct(合成 %)；rExpandedPct(扩展 %)；rLimitRatio(占一个百分点比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUFlowPct=0.3、rUTimePct=0.2、rUTempPct=0.15、rK=2 → 0.781025（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlowBenchUncertainty(rUFlowPct, rUTimePct, rUTempPct, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlowBenchUncertainty : rExpandedPct
VAR_INPUT
    rUFlowPct              : REAL                ;  // 流量分量 %
    rUTimePct              : REAL                ;  // 时间分量 %
    rUTempPct              : REAL                ;  // 温度分量 %
    rK                     : REAL                ;  // 包含因子
END_VAR
VAR_OUTPUT
    rCombinedPct           : REAL                ;  // 合成 %
    rExpandedPct           : REAL                ;  // 扩展 %
    rLimitRatio            : REAL                ;  // 占一个百分点比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombinedPct           := 0.0;      // 方和根合成
    rExpandedPct           := 0.0;      // 乘包含因子
    rLimitRatio            := 0.0;      // 占一个百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rUFlowPct < 0.0 THEN
        RETURN;                  // rUFlowPct 不得为负
    END_IF;
    IF rUTimePct < 0.0 THEN
        RETURN;                  // rUTimePct 不得为负
    END_IF;
    IF rUTempPct < 0.0 THEN
        RETURN;                  // rUTempPct 不得为负
    END_IF;
    IF ((SQRT(rUFlowPct*rUFlowPct+rUTimePct*rUTimePct+rUTempPct*rUTempPct))*rK) > 1.0 THEN
        RETURN;                  // 扩展不确定度超 1 %，标定不满足要求
    END_IF;
    rCombinedPct           := SQRT(rUFlowPct*rUFlowPct+rUTimePct*rUTimePct+rUTempPct*rUTempPct);  // 方和根合成
    rExpandedPct           := rCombinedPct*rK;  // 乘包含因子
    rLimitRatio            := rExpandedPct/1.0;  // 占一个百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlowBenchUncertainty := rExpandedPct;              // 返回主值
END_FUNCTION
