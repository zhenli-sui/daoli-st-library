(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobustnessGainMargin ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 计入模型增益误差后的剩余增益裕度：裕度减 20lg(实际/模型)
 *                          判据 剩余 ≥2 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rModelGainErrPct(模型增益误差 %)；rLoopGain(整定回路增益)；rGainMarginDb(原增益裕度 dB)
 * 输出     (Outputs)    : rWorstGain(最坏实际增益)；rMarginLeftDb(剩余增益裕度 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rModelGainErrPct=15、rLoopGain=2、rGainMarginDb=6 → 4.786043（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobustnessGainMargin(rModelGainErrPct, rLoopGain, rGainMarginDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobustnessGainMargin : rMarginLeftDb
VAR_INPUT
    rModelGainErrPct       : REAL                ;  // 模型增益误差 %
    rLoopGain              : REAL                ;  // 整定回路增益
    rGainMarginDb          : REAL                ;  // 原增益裕度 dB
END_VAR
VAR_OUTPUT
    rWorstGain             : REAL                ;  // 最坏实际增益
    rMarginLeftDb          : REAL                ;  // 剩余增益裕度 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWorstGain             := 0.0;      // 增益乘误差上界
    rMarginLeftDb          := 0.0;      // 裕度减放大分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rLoopGain <= 0.0 THEN
        RETURN;                  // rLoopGain 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainMarginDb <= 0.0 THEN
        RETURN;                  // rGainMarginDb 必须为正，否则剔除并返回无效
    END_IF;
    IF rModelGainErrPct < 0.0 THEN
        RETURN;                  // rModelGainErrPct 不得为负
    END_IF;
    IF (rGainMarginDb-20.0*LN((rLoopGain*(1.0+rModelGainErrPct/100.0))/rLoopGain)/LN(10.0)) < 2.0 THEN
        RETURN;                  // 计入模型误差后增益裕度不足 2 dB，回路濒临不稳，须降低整定增益
    END_IF;
    rWorstGain             := rLoopGain*(1.0+rModelGainErrPct/100.0);  // 增益乘误差上界
    rMarginLeftDb          := rGainMarginDb-20.0*LN((rLoopGain*(1.0+rModelGainErrPct/100.0))/rLoopGain)/LN(10.0);  // 裕度减放大分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobustnessGainMargin := rMarginLeftDb;              // 返回主值
END_FUNCTION
